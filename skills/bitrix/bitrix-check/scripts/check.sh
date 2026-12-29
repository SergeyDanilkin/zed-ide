#!/usr/bin/env bash
# Проверка локальной копии сайта на Битриксе: синтаксис изменённых PHP, ответы страниц, новые записи в логе.
# Запускать из папки проекта: check.sh [/путь/ ...]   Без аргументов проверяется главная.
# BASE_URL — адрес сайта (по умолчанию http://<имя папки>), BASE_REF — с чем сравнивать изменения
# (по умолчанию основная ветка origin), JOBS — число параллельных проверок (4),
# END_MARK — текст в конце целой страницы (по умолчанию </html>),
# NOISE — регулярное выражение для известных ошибок, которые нужно пропустить.
set -u
DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "FAIL запускать из git-репозитория сайта"; exit 2; }
[ -d "$ROOT/bitrix" ] || { echo "FAIL в $ROOT нет папки bitrix"; exit 2; }
cd "$ROOT" || exit 2
export XDEBUG_MODE=off
export BASE_URL=${BASE_URL:-http://$(basename "$ROOT")}
export END_MARK=${END_MARK:-</html>}
JOBS=${JOBS:-4}
NOISE=${NOISE:-}
fail=0

if [ -z "${BASE_REF:-}" ]; then
	for r in "$(git symbolic-ref -q --short refs/remotes/origin/HEAD)" origin/main origin/master; do
		[ -n "$r" ] && git rev-parse -q --verify "$r^{commit}" >/dev/null && { BASE_REF=$r; break; }
	done
fi

lint() {
	out=$(php -l "$1" 2>&1) || { echo "FAIL $1"; echo "$out"; exit 1; }
}
page() {
	tmp=$(mktemp)
	res=$(curl -sS -m 50 -o "$tmp" -w '%{http_code} %{time_total}s %{redirect_url}' "$BASE_URL$1" 2>&1)
	mark=ok
	case $res in
		200*)
			grep -qiF -- "$END_MARK" "$tmp" || mark="FAIL страница оборвана, нет $END_MARK"
			grep -qE '(Fatal|Parse) error|\[(Error|TypeError|ErrorException|ArgumentCountError)\]' "$tmp" && mark='FAIL ошибка PHP в HTML'
			;;
		3*) mark='редирект, содержимое не проверено' ;;
		*) mark=FAIL ;;
	esac
	rm -f "$tmp"
	echo "$mark | $1 | $res"
	[[ $mark != FAIL* ]]
}
export -f lint page

echo "== Синтаксис PHP (изменения относительно ${BASE_REF:-?} + незакоммиченные)"
base=$(git merge-base "${BASE_REF:-}" HEAD 2>/dev/null) || { echo "FAIL не найдена основная ветка, задайте BASE_REF"; exit 2; }
files=()
while IFS= read -r -d '' f; do
	[[ $f == *.php && -f $f ]] && files+=("$f")
done < <({ git diff --name-only -z --diff-filter=d "$base"; git ls-files -z --others --exclude-standard; } | sort -zu)
if [ ${#files[@]} -gt 0 ]; then
	printf '%s\0' "${files[@]}" | xargs -0 -P "$JOBS" -I{} bash -c 'lint "$1"' _ {} || fail=1
fi
echo "проверено файлов: ${#files[@]}"

log=$(php -d display_errors=0 "$DIR/log-path.php" "$ROOT" 2>/dev/null)
before=$(stat -c %s "$log" 2>/dev/null || echo 0)

echo "== Страницы $BASE_URL"
[ $# -gt 0 ] || set -- /
printf '%s\0' "$@" | xargs -0 -P "$JOBS" -I{} bash -c 'page "$1"' _ {} || fail=1

echo "== Лог исключений"
if [ -z "$log" ]; then
	echo "выключен в bitrix/.settings.php, ошибки проверены только по HTML"
else
	after=$(stat -c %s "$log" 2>/dev/null || echo 0)
	# При достижении log_size Битрикс переносит файл в *.old и начинает новый
	if [ "$after" -lt "$before" ]; then
		echo "лог ротирован во время проверки: начало новых записей смотри в $log.old"
		before=0
	fi
	# Запись: строка с датой, следующая строка — сообщение, затем файл:строка и стек
	msgs=$(tail -c +"$((before + 1))" "$log" 2>/dev/null |
		awk '/^[0-9-]+ [0-9:]+ - Host:/ {getline m; getline f; print m " @ " f}' | sort | uniq -c | cut -c1-400)
	if [ -n "$NOISE" ]; then
		grep -qE "$NOISE" <<<"$msgs" && echo "известные ошибки (NOISE) пропущены"
		msgs=$(grep -vE "$NOISE" <<<"$msgs")
	fi
	if [ -n "$msgs" ]; then echo "$msgs"; fail=1; else echo "новых ошибок нет: $log"; fi
fi

[ $fail -eq 0 ] && echo "ИТОГ: ok" || echo "ИТОГ: есть проблемы"
exit $fail
