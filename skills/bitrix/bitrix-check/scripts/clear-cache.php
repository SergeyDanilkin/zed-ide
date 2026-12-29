<?php
// Сбрасывает кеш компонентов и managed-кеш ЛОКАЛЬНОЙ копии. Только CLI.
// php clear-cache.php [корень сайта]   Без аргумента берётся текущая папка.
if (PHP_SAPI !== 'cli') {
	exit;
}
$root = realpath($argv[1] ?? getcwd());
if ($root === false || !is_file($root . '/bitrix/modules/main/include/prolog_before.php')) {
	fwrite(STDERR, "Отказ: здесь нет Битрикса\n");
	exit(1);
}
if (!str_ends_with(basename($root), '.local')) {
	fwrite(STDERR, "Отказ: имя папки не заканчивается на .local, это может быть не локальная копия ($root)\n");
	exit(1);
}
$_SERVER['DOCUMENT_ROOT'] = $root;
define('NO_KEEP_STATISTIC', true);
define('NOT_CHECK_PERMISSIONS', true);
define('NO_AGENT_CHECK', true);
require $root . '/bitrix/modules/main/include/prolog_before.php';
BXClearCache(true);
\Bitrix\Main\Application::getInstance()->getManagedCache()->cleanAll();
\Bitrix\Main\Application::getInstance()->getTaggedCache()->deleteAllTags();
echo "Кеш сброшен\n";
