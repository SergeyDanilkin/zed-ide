#!/usr/bin/env bash
# Подключает к проекту общие скилы и скилы одного стека.
#   link.sh bitrix  [папка проекта]   common + bitrix
#   link.sh laravel [папка проекта]   common + laravel
#   link.sh off     [папка проекта]   убрать симлинки
# Без папки берётся текущая. Меняются только симлинки, ведущие в эту папку skills.
# В .git/hooks добавляются проверки перед коммитом и отправкой, чужие хуки не трогаем.
set -eu
SKILLS=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)
stack=${1:-}
case $stack in
	bitrix | laravel) groups=(common "$stack") ;;
	off) groups=() ;;
	*) sed -n '2,7s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; exit 2 ;;
esac
project=$(cd "${2:-.}" && pwd)

case $stack in
	bitrix) [ -d "$project/bitrix" ] || { echo "Отказ: в $project нет папки bitrix"; exit 1; } ;;
	laravel) [ -f "$project/artisan" ] || { echo "Отказ: в $project нет файла artisan"; exit 1; } ;;
esac

# Симлинки содержат путь этого компьютера, поэтому прячем их от git только локально
exclude=
if git -C "$project" rev-parse --git-dir >/dev/null 2>&1; then
	exclude=$(cd "$project" && realpath -m "$(git rev-parse --git-path info/exclude)")
	prefix=$(git -C "$project" rev-parse --show-prefix)
fi

for target in .claude/skills .agents/skills; do
	dir=$project/$target
	if [ -d "$dir" ]; then
		for link in "$dir"/*; do
			if [ -L "$link" ] && [[ $(readlink "$link") == "$SKILLS"/* ]]; then rm "$link"; fi
		done
	fi
	for group in ${groups[@]+"${groups[@]}"}; do
		for skill in "$SKILLS/$group"/*/; do
			skill=${skill%/}
			name=$(basename "$skill")
			if [ -e "$dir/$name" ] || [ -L "$dir/$name" ]; then
				echo "пропущен $target/$name: в проекте есть свой"
				continue
			fi
			mkdir -p "$dir"
			ln -s "$skill" "$dir/$name"
			if [ -n "$exclude" ]; then
				line=/$prefix$target/$name
				mkdir -p "$(dirname "$exclude")"
				grep -qxF -- "$line" "$exclude" 2>/dev/null || echo "$line" >>"$exclude"
			fi
			echo "подключён $target/$name"
		done
	done
done

# Хуки: отладка и секреты перед коммитом, имя ветки перед отправкой
if [ -n "$exclude" ]; then
	hooks=$(cd "$project" && realpath -m "$(git rev-parse --git-path hooks)")
	for hook in "$SKILLS"/common/gitlab-flow/hooks/*; do
		link=$hooks/$(basename "$hook")
		if [ -L "$link" ] && [[ $(readlink "$link") == "$SKILLS"/* ]]; then rm "$link"; fi
		[ "$stack" = off ] && continue
		if [ -n "$(git -C "$project" config core.hooksPath)" ] || [ -e "$link" ] || [ -L "$link" ]; then
			echo "пропущен хук $(basename "$hook"): в проекте есть свои"
			continue
		fi
		mkdir -p "$hooks"
		ln -s "$hook" "$link"
		echo "подключён хук $(basename "$hook")"
	done
fi
