<?php

// Ссылка на форму нового MR в GitLab с заполненными полями. Ничего не отправляет.
// php mr-url.php <основная ветка> <название> <файл с описанием> [ветка]

[, $target, $title, $file] = $argv + array_fill(0, 4, '');
$git = static fn (string $args): string => trim((string) shell_exec("git $args"));
$branch = $argv[4] ?? $git('branch --show-current');

if ($target === '' || $title === '' || $branch === '' || !is_file($file)) {
    fwrite(STDERR, "Нужно: mr-url.php <основная ветка> <название> <файл с описанием> [ветка]\n");
    exit(2);
}

// git@host:группа/проект.git, ssh://git@host:22/группа/проект.git, https://логин:токен@host/группа/проект.git
$path = preg_replace(['#^[a-z]+://#', '#^[^@/]*@#', '#:\d+/#', '#:#', '#\.git$#'], ['', '', '/', '/', ''], $git('remote get-url origin'));

if (!str_contains(explode('/', $path)[0], 'gitlab')) {
    fwrite(STDERR, 'origin не на GitLab: ' . explode('/', $path)[0] . "\n");
    exit(2);
}

$url = "https://$path/-/merge_requests/new?" . http_build_query(['merge_request' => [
    'source_branch' => $branch,
    'target_branch' => $target,
    'title' => $title,
    'description' => trim(file_get_contents($file)),
]], '', '&', PHP_QUERY_RFC3986);

echo $url, "\n";

if (strlen($url) > 8000) {
    fwrite(STDERR, 'Ссылка длинная (' . strlen($url) . " байт), сервер может её не принять: сократите описание или вставьте его вручную\n");
    exit(3);
}
