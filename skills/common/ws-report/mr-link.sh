#!/usr/bin/env bash
# Печатает ссылку на MR текущей (или указанной) ветки в GitLab. Только чтение.
# mr-link.sh [ветка]   Код 1 — MR не найден, 2 — сервер не GitLab.
set -eu
branch=${1:-$(git branch --show-current)}
[ -n "$branch" ] || { echo "ветка не определена" >&2; exit 1; }
url=$(git remote get-url origin)
# git@host:группа/проект.git, ssh://git@host/группа/проект.git, https://логин:токен@host/группа/проект.git
path=$(sed -E 's#^[a-z]+://##; s#^[^@/]*@##; s#:[0-9]+/#/#; s#:#/#; s#\.git$##' <<<"$url")
[[ ${path%%/*} == *gitlab* ]] || { echo "origin не на GitLab: ${path%%/*}" >&2; exit 2; }
sha=$(git ls-remote origin "refs/heads/$branch" | cut -f1)
# Ветку после слияния удаляют, тогда берём локальный коммит
[ -n "$sha" ] || sha=$(git rev-parse -q --verify "refs/heads/$branch^{commit}") || { echo "ветки $branch нет" >&2; exit 1; }
id=$(git ls-remote origin 'refs/merge-requests/*/head' | awk -v s="$sha" '$1 == s {split($2, p, "/"); print p[3]}' | sort -n | tail -1)
[ -n "$id" ] || { echo "MR для $branch не найден" >&2; exit 1; }
echo "https://$path/-/merge_requests/$id"
