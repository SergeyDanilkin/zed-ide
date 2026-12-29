<?php
// Печатает путь к логу исключений из bitrix/.settings.php или пустую строку, если лог выключен.
// php log-path.php <корень сайта>
if (PHP_SAPI !== 'cli') {
	exit;
}
$root = rtrim($argv[1] ?? '', '/');
$settings = @include $root . '/bitrix/.settings.php';
$log = is_array($settings) ? ($settings['exception_handling']['value']['log'] ?? null) : null;
if (is_array($log)) {
	$file = $log['settings']['file'] ?? 'bitrix/modules/error.log';
	echo $file[0] === '/' ? $file : $root . '/' . $file;
}
