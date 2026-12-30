#!/usr/bin/env bash
# Проверка локального сайта на Laravel: синтаксис и стиль изменённых PHP, тесты, миграции, страницы, лог.
# Запускать из папки проекта: check.sh [/путь/ ...]   Без аргументов проверяется главная.
# TESTS — аргументы для artisan test (TESTS='--filter=Cart'), TESTS=0 — без тестов.
# BASE_URL — адрес сайта (по умолчанию APP_URL из .env), BASE_REF — с чем сравнивать (основная ветка origin),
# JOBS — число параллельных проверок (4), NOISE — регулярное выражение для известных ошибок в логе.
set -u
ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "FAIL запускать из git-репозитория"; exit 2; }
cd "$ROOT" || exit 2
[ -f artisan ] || { echo "FAIL в $ROOT нет файла artisan"; exit 2; }
export XDEBUG_MODE=off
JOBS=${JOBS:-4}
NOISE=${NOISE:-}
TESTS=${TESTS:-}
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

envval() { sed -n "s/^$2=//p" "$1" 2>/dev/null | tail -1 | tr -d "\"'\r"; }
export BASE_URL=${BASE_URL:-$(envval .env APP_URL)}
BASE_URL=${BASE_URL%/}

if [ -z "${BASE_REF:-}" ]; then
	for r in "$(git symbolic-ref -q --short refs/remotes/origin/HEAD)" origin/main origin/master; do
		[ -n "$r" ] && git rev-parse -q --verify "$r^{commit}" >/dev/null && { BASE_REF=$r; break; }
	done
fi
base=$(git merge-base "${BASE_REF:-}" HEAD 2>/dev/null) || { echo "FAIL не найдена основная ветка, задайте BASE_REF"; exit 2; }

files=()
while IFS= read -r -d '' f; do
	[[ $f == *.php && -f $f ]] && files+=("$f")
done < <({ git diff --name-only -z --diff-filter=d "$base"; git ls-files -z --others --exclude-standard; } | sort -zu)

lint() { out=$(php -l "$1" 2>&1) || { echo "FAIL $1"; echo "$out"; exit 1; }; }
page() {
	t=$(mktemp)
	res=$(curl -sS -m 50 -o "$t" -w '%{http_code} %{time_total}s %{redirect_url}' "$BASE_URL$1" 2>&1)
	case $res in
		200*) mark=ok; grep -qE '(Fatal|Parse) error' "$t" && mark='FAIL ошибка PHP в HTML' ;;
		3*) mark='редирект, содержимое не проверено' ;;
		*) mark=FAIL ;;
	esac
	rm -f "$t"
	echo "$mark | $1 | $res"
	[[ $mark != FAIL* ]]
}
export -f lint page

# Тесты с RefreshDatabase стирают базу, поэтому без отдельной тестовой базы их не запускаем
test_db() {
	local x
	for x in phpunit.xml phpunit.xml.dist; do
		[ -f "$x" ] || continue
		php -r '$x = simplexml_load_file($argv[1]); foreach (["env", "server"] as $t) foreach ($x->php->$t ?? [] as $e) if ((string) $e["name"] === "DB_DATABASE") { echo $e["value"]; exit; }' "$x"
		break
	done
}
run_tests() {
	local db work
	[ "$TESTS" = 0 ] && { echo "пропущены по просьбе (TESTS=0)"; return; }
	[ -f bootstrap/cache/config.php ] && { echo "FAIL не запущены: конфигурация закеширована, и тесты пойдут в рабочую базу. Сначала php artisan config:clear"; return 1; }
	db=$(test_db); db=${db:-$(envval .env.testing DB_DATABASE)}
	work=$(envval .env DB_DATABASE)
	[ -n "$db" ] && [ "$db" != "$work" ] || { echo "FAIL не запущены: в phpunit.xml нет отдельной тестовой базы"; return 1; }
	echo "база: $db"
	# shellcheck disable=SC2086
	env -u DB_DATABASE -u DB_URL -u DATABASE_URL php artisan test --compact --no-ansi $TESTS >"$tmp/test.out" 2>&1
	local code=$?
	if [ $code -eq 0 ]; then tail -4 "$tmp/test.out"; else echo "FAIL"; tail -60 "$tmp/test.out"; fi
	return $code
}

log=$(ls -t storage/logs/laravel*.log 2>/dev/null | head -1)
before=$(stat -c %s "$log" 2>/dev/null || echo 0)

# Долгие проверки идут одновременно, вывод печатается по порядку
run_tests >"$tmp/tests" 2>&1 & tests_pid=$!
{
	if [ ${#files[@]} -eq 0 ]; then echo "изменённых PHP нет"
	elif [ ! -x vendor/bin/pint ]; then echo "Pint не установлен"
	else
		php=(); for f in "${files[@]}"; do [[ $f == *.blade.php ]] || php+=("$f"); done
		if [ ${#php[@]} -eq 0 ]; then echo "изменены только шаблоны Blade"
		else vendor/bin/pint --test --no-ansi --no-interaction "${php[@]}" || { echo "FAIL исправить: vendor/bin/pint --dirty"; exit 1; }; fi
	fi
} >"$tmp/pint" 2>&1 & pint_pid=$!
{
	out=$(php artisan migrate:status --pending --no-ansi 2>&1); code=$?
	if grep -qi 'no pending' <<<"$out"; then echo "невыполненных нет"
	elif [ $code -ne 0 ] && ! grep -q 'Pending' <<<"$out"; then echo "FAIL не удалось проверить"; tail -3 <<<"$out"; exit 1
	else echo "ВНИМАНИЕ, не выполнены:"; grep 'Pending' <<<"$out"; fi
} >"$tmp/migrations" 2>&1 & migrations_pid=$!

echo "== Синтаксис PHP (изменения относительно ${BASE_REF:-?} + незакоммиченные)"
if [ ${#files[@]} -gt 0 ]; then
	printf '%s\0' "${files[@]}" | xargs -0 -P "$JOBS" -I{} bash -c 'lint "$1"' _ {} || fail=1
fi
echo "проверено файлов: ${#files[@]}"

echo "== Страницы $BASE_URL"
[ $# -gt 0 ] || set -- /
printf '%s\0' "$@" | xargs -0 -P "$JOBS" -I{} bash -c 'page "$1"' _ {} || fail=1

echo "== Стиль (Pint)"; wait $pint_pid || fail=1; cat "$tmp/pint"
echo "== Миграции"; wait $migrations_pid || fail=1; cat "$tmp/migrations"
echo "== Тесты"; wait $tests_pid || fail=1; cat "$tmp/tests"

echo "== Лог"
now=$(ls -t storage/logs/laravel*.log 2>/dev/null | head -1)
if [ -z "$now" ]; then echo "файла нет, ошибки проверены только по страницам"
else
	[ "$now" = "$log" ] || before=0
	[ "$(stat -c %s "$now")" -ge "$before" ] || before=0
	# Записи testing.* оставляют сами тесты, их результат уже показан выше
	msgs=$(tail -c +"$((before + 1))" "$now" | grep -aE '^\[[^]]+\] [^ ]+\.(ERROR|CRITICAL|ALERT|EMERGENCY): ' | grep -avE '^\[[^]]+\] testing\.' |
		sed -E 's/^\[[^]]+\] //' | cut -c1-300 | sort | uniq -c)
	[ -n "$NOISE" ] && msgs=$(grep -vE "$NOISE" <<<"$msgs")
	if [ -n "$msgs" ]; then echo "$msgs"; fail=1; else echo "новых ошибок нет: $now"; fi
fi

[ $fail -eq 0 ] && echo "ИТОГ: ok" || echo "ИТОГ: есть проблемы"
exit $fail
