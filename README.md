# zed-ide

Мои настройки редактора [Zed](https://zed.dev) для PHP-разработки под Manjaro Linux: 1С-Битрикс, Laravel и фронтенд.

Проверено на Zed 1.32.0 и PHP 8.5, декабрь 2026.

| Файл | Назначение |
| --- | --- |
| `README.md` | Плагины, глобальные настройки, шпаргалка |
| `bitrix.json` | Шаблон `.zed/settings.json` для проектов на 1С-Битрикс |
| `laravel.json` | Шаблон `.zed/settings.json` для проектов на Laravel |
| `tasks/laravel.json` | Шаблон `.zed/tasks.json` для Laravel |
| `debug.json` | Шаблон `.zed/debug.json` для отладки PHP |
| `keymap.json` | Свои хоткеи |
| `snippets/snippets.json` | Свои сниппеты для всех типов файлов |

Скилы для ИИ-агентов — в отдельном репозитории [ai-skills](https://github.com/SergeyDanilkin/ai-skills).

- [Быстрый старт](#быстрый-старт)
- [Плагины](#плагины)
- [Форматтеры](#форматтеры)
- [Глобальные настройки](#глобальные-настройки)
- [Настройки проектов](#настройки-проектов)
- [Шпаргалка](#шпаргалка)

## Быстрый старт

1. Установить [плагины](#плагины) и [форматтеры](#форматтеры).
2. Перенести [глобальные настройки](#глобальные-настройки) в `~/.config/zed/settings.json`.
3. Скопировать шаблон в проект:

```bash
mkdir -p .zed
cp ~/Tools/zed-ide/bitrix.json .zed/settings.json    # 1С-Битрикс
cp ~/Tools/zed-ide/laravel.json .zed/settings.json   # Laravel

# По желанию
cp ~/Tools/zed-ide/tasks/laravel.json .zed/tasks.json
cp ~/Tools/zed-ide/debug.json .zed/debug.json
```

Если такой файл в `.zed` уже есть, команда `cp` его перезапишет.

## Плагины

| Группа | Плагины |
| --- | --- |
| PHP | PHP, PHP Snippets, Laravel, Blade |
| Вёрстка | HTML, HTML Snippets, Emmet, SCSS, Tailwind Theme |
| JavaScript | JavaScript Snippets |
| Данные и конфиги | SQL, Prisma, XML, JSON5, env, LOG |
| Git | Git Firefly |
| Орфография | Codebook |
| Оформление | Catppuccin, Catppuccin Icons, GitHub Theme |

## Форматтеры

### PHP: Pint

В Laravel-проектах используется версия из `vendor/bin/pint`, глобальная нужна для остального:

```bash
composer global require laravel/pint
composer global config bin-dir --absolute   # путь к папке с бинарниками
```

Добавить в конец `~/.zshrc` и `~/.bashrc`, затем перезапустить терминал:

```bash
export PATH="$HOME/.config/composer/vendor/bin:$PATH"
```

Zed передаёт код форматтеру через stdin и забирает результат из stdout. Поэтому Pint нужно вызывать с `--stdin-filename={buffer_path}`. Вариант `--quiet {buffer_path}` правит файл на диске и ничего не выводит.

### Blade: blade-formatter

```bash
npm install -g blade-formatter
```

## Глобальные настройки

`~/.config/zed/settings.json`. Здесь нет личных данных: ключей, SSH-подключений и разрешений агента.

```jsonc
{
    // Агенты
    "agent_servers": {
        "claude-acp": { "type": "registry" },
        "opencode": { "type": "registry" },
    },
    "agent": {
        "default_profile": "write",
        "single_file_review": true,
        "tool_permissions": { "default": "confirm" },
    },
    "private_files": ["**/.env*", "**/.settings.php", "**/dbconn.php", "**/*.pem", "**/*.key"],
    "telemetry": {
        "diagnostics": false,
        "metrics": false,
    },

    // Внешний вид
    "theme": "Catppuccin Frappé",
    "buffer_font_family": "JetBrains Mono",
    "buffer_font_weight": 450,
    "buffer_font_features": { "calt": true, "liga": true },
    "buffer_font_size": 16,
    "buffer_line_height": { "custom": 1.35 },
    "ui_font_size": 15,
    "cursor_blink": true,
    "cursor_shape": "bar",
    "show_whitespaces": "selection",
    "indent_guides": { "enabled": true, "coloring": "indent_aware" },
    "wrap_guides": [120],
    "show_wrap_guides": true,
    "scrollbar": { "show": "auto" },
    "toolbar": { "breadcrumbs": true },
    "tabs": {
        "file_icons": true,
        "git_status": true,
        "close_position": "right",
    },

    // Поведение
    "cli_default_open_behavior": "existing_window",
    "when_closing_with_no_tabs": "keep_window_open",
    "vim_mode": false,
    "relative_line_numbers": "disabled",
    "scroll_beyond_last_line": "one_page",
    "inlay_hints": { "enabled": true },
    "git": {
        "inline_blame": { "enabled": true, "delay_ms": 600 },
    },
    "file_finder": { "modal_max_width": "large" },

    // Редактирование и сохранение
    "tab_size": 4,
    "hard_tabs": false,
    "preferred_line_length": 120,
    "soft_wrap": "none",
    "autosave": "on_focus_change",
    "format_on_save": "on",
    "remove_trailing_whitespace_on_save": true,
    "ensure_final_newline_on_save": true,

    // Панели
    "terminal": {
        "font_size": 14,
        "working_directory": "current_project_directory",
    },
    "project_panel": {
        "dock": "left",
        "auto_fold_dirs": true,
        "git_status": true,
    },
    "outline_panel": { "dock": "right" },

    "languages": {
        "PHP": {
            "language_servers": ["intelephense", "!phpantom", "!phpactor", "!devsense"],
            "colorize_brackets": true,
            "tab_size": 4,
            "format_on_save": "on",
        },
        "Blade": {
            "tab_size": 4,
            "format_on_save": "on",
            "formatter": {
                "external": {
                    "command": "blade-formatter",
                    "arguments": ["--stdin", "--indent-size", "4"],
                },
            },
        },
        "HTML": {
            "tab_size": 2,
            "format_on_save": "on",
            "language_servers": ["tailwindcss-language-server", "html-language-server"],
        },
        "CSS": { "tab_size": 2 },
        "SCSS": { "tab_size": 2 },
        "JavaScript": { "tab_size": 2, "format_on_save": "on" },
        "TypeScript": { "tab_size": 2, "format_on_save": "on" },
        "JSON": { "tab_size": 2 },
        "SQL": { "tab_size": 4 },
    },

    "lsp": {
        "intelephense": {
            "initialization_options": {
                "licenceKey": "", // свой ключ, в репозиторий не добавлять
                "storagePath": "/home/ваш_юзер/.cache/intelephense",
                "clearCache": false,
            },
            "settings": {
                "format": { "enable": true, "braces": "psr12" },
                "files": {
                    "maxSize": 10000000,
                    "associations": ["**/*.php"],
                    "exclude": [
                        "**/.git/**",
                        "**/.svn/**",
                        "**/.hg/**",
                        "**/CVS/**",
                        "**/.DS_Store/**",
                        "**/node_modules/**",
                    ],
                },
                "environment": {
                    "phpVersion": "8.3.0",
                    "includePaths": [],
                },
            },
        },
    },

    "file_scan_exclusions": [
        "**/.git",
        "**/.svn",
        "**/.hg",
        "**/CVS",
        "**/.DS_Store",
        "**/Thumbs.db",
        "**/node_modules",
        "**/.next",
        "**/dist",
        "**/build",
        "**/target",
        "**/.venv",
        "**/venv",
    ],
}
```

Свои хоткеи лежат в `keymap.json`, сниппеты — в `snippets/snippets.json`. Их место: `~/.config/zed/keymap.json` и `~/.config/zed/snippets/snippets.json`. Имя файла важно: `snippets.json` работает во всех языках, а `php.json` — только в PHP.

| Сниппет | Что вставляет |
| --- | --- |
| `b_eob` | Выборка элементов инфоблока с полями и свойствами |
| `b_prolog` | Подключение ядра Битрикса без шаблона |
| `b_setproperty` | Обновление свойства элемента |
| `rip` | Блок с `die()` только для своего IP. Вместо `127.0.0.1` подставить свой |
| `printr` | `print_r` в теге `<pre>` |
| `<?`, `<?=` | Теги PHP |

## Настройки проектов

Настройки из `.zed/settings.json` действуют поверх глобальных. Две особенности:

- Списки вроде `file_scan_exclusions` заменяют глобальные целиком, а не дополняют их.
- `format_on_save` внутри `languages` приоритетнее общего значения. Чтобы отключить форматирование в проекте, его нужно выключить для каждого языка.

### 1С-Битрикс (`bitrix.json`)

- Форматирование при сохранении выключено, чтобы правки в старом коде не засоряли диффы.
- Отступы в PHP и JavaScript — табы.
- Ядро лежит в самом проекте и индексируется, поэтому работают подсказки по `CIBlockElement` и `Bitrix\Main\*`. Отдельная копия ядра и `includePaths` не нужны.
- Из индекса исключены кеш, `upload`, языковые файлы и дистрибутивы модулей.
- `dbconn.php`, `.settings.php` и `license_key.php` помечены как приватные.

Под проект меняется `phpVersion`: в шаблоне 8.5, это версия локального PHP. Если на сервере версия ниже, лучше указать серверную.

### Laravel (`laravel.json`)

- PHP форматируется через Pint из `vendor/bin`.
- Подключён MCP-сервер Laravel Boost, чтобы агент видел структуру приложения. Нужен пакет `laravel/boost`.
- `vendor` и `storage` скрыты из дерева и поиска, при этом `vendor` индексируется для подсказок.
- `phpVersion` — минимальная версия из `composer.json`.

### Фронтенд

Отдельного шаблона нет. Если папку сборки нужно видеть в дереве, скопируйте в проект глобальный список `file_scan_exclusions` без `**/dist`.

### Задачи

Файл `.zed/tasks.json`, запуск через `Alt + Shift + T`. В шаблоне для Laravel есть тесты, `composer dev`, Pint и сборка. Имена скриптов сверьте с `package.json` и `composer.json` проекта.

В задачах Laravel Xdebug отключён, чтобы он не замедлял команды.

### Отладка PHP

1. Нужен Xdebug с `xdebug.mode=debug`, `xdebug.start_with_request=yes` и портом 9003.
2. Поставить точку останова и запустить в Zed отладку «PHP: слушать Xdebug».
3. Открыть страницу сайта в браузере.

## Шпаргалка

Стандартная раскладка Zed для Linux. Свои хоткеи отмечены звёздочкой.

### Поиск и навигация

| Хоткей | Действие |
| --- | --- |
| `Ctrl + P` | Найти файл по имени |
| `Ctrl + Shift + P` | Палитра команд |
| `Ctrl + F` | Поиск в текущем файле |
| `Ctrl + Shift + F` | Поиск по всему проекту |
| `Ctrl + T` | Поиск символа по проекту |
| `Ctrl + Shift + O` | Переход к методу или классу в файле |
| `F12` | Перейти к определению |
| `Shift + F12` | Перейти к реализации |
| `Alt + Shift + F12` | Найти все использования |
| `Ctrl + Alt + -` | Назад |
| `Ctrl + Alt + _` | Вперёд |

### Код

| Хоткей | Действие |
| --- | --- |
| `Ctrl + D` \* | Дублировать строку |
| `F2` | Переименовать символ |
| `Ctrl + .` | Быстрые исправления |
| `Ctrl + Shift + I` | Форматировать файл |
| `Ctrl + Shift + M` | Список ошибок проекта |

### Панели и терминал

| Хоткей | Действие |
| --- | --- |
| `Ctrl + B` | Левая панель |
| `Ctrl + Alt + B` | Правая панель |
| `Ctrl + Shift + E` | Дерево файлов |
| `Ctrl + Shift + G` | Панель Git |
| `` Ctrl + ` `` | Открыть или скрыть терминал |
| `Ctrl + ~` | Новый терминал |
| `Ctrl + Shift + T` | Вернуть закрытую вкладку |
| `Alt + Shift + T` | Запустить задачу |
| `Ctrl + Shift + C` / `Ctrl + Shift + V` | Копировать / вставить в терминале |

### ИИ-агент

| Хоткей | Действие |
| --- | --- |
| `Ctrl + ?` | Перейти в панель агента |
| `Ctrl + N` | Новый диалог (в панели агента) |
| `Ctrl + Enter` | Генерация кода на месте курсора |

### Vim

Сейчас режим выключен. Включается настройкой `"vim_mode": true`. Команды нажимаются в Normal mode, после `Esc`.

Свой хоткей `Ctrl + D` может перекрыть прокрутку на полстраницы.

<details>
<summary>Команды Vim</summary>

| Команда | Действие |
| --- | --- |
| `h` `j` `k` `l` | Влево, вниз, вверх, вправо |
| `w` / `b` / `e` | Слово вперёд / слово назад / конец слова |
| `0` / `$` | Начало / конец строки |
| `gg` / `G` | Начало / конец файла |
| `Ctrl + d` / `Ctrl + u` | Полстраницы вниз / вверх |
| `%` | Парная скобка |
| `gt` / `gT` | Следующая / предыдущая вкладка |
| `/текст` / `?текст` | Поиск вперёд / назад |
| `n` / `N` | Следующее / предыдущее совпадение |
| `*` / `#` | Слово под курсором вперёд / назад |
| `fX` / `tX` | До символа X / перед символом X |
| `;` / `,` | Повторить `f`/`t` / в обратную сторону |
| `u` / `Ctrl + r` | Отменить / повторить |
| `dd` / `yy` | Вырезать / скопировать строку |
| `p` / `P` | Вставить после / перед курсором |
| `o` / `O` | Новая строка снизу / сверху |
| `diw` / `ciw` | Удалить / изменить слово |
| `di"` / `ci"` | Удалить / изменить текст в кавычках |
| `da"` / `ca"` | То же вместе с кавычками |
| `di'` / `ci'` | Удалить / изменить текст в одинарных кавычках |
| `cit` | Изменить содержимое тега |
| `dat` | Удалить тег целиком |
| `yi"` / `yit` | Скопировать текст в кавычках / внутри тега |
| `>>` / `<<` | Увеличить / уменьшить отступ |
| `==` / `=ap` | Выровнять строку / абзац |

</details>
