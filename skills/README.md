# Скилы

Инструкции для ИИ-агентов, разделённые по стеку. К проекту подключаются общие скилы и один набор: Битрикс или Laravel.

| Набор | Скил | Когда нужен |
| --- | --- | --- |
| `common` | [task-flow](common/task-flow/SKILL.md) | Разобрать задачу, проверить перед сдачей, написать отчёт |
| `common` | [gitlab-flow](common/gitlab-flow/SKILL.md) | Ветки, коммиты, merge request, правки с боевого сервера |
| `common` | [ws-start](common/ws-start/SKILL.md) | Начать задачу Worksection: разобрать, задать вопросы, создать ветку |
| `common` | [mr](common/mr/SKILL.md) | Проверить ветку, отправить и создать MR с описанием |
| `common` | [ws-report](common/ws-report/SKILL.md) | Написать в задачу Worksection, что сделано, со ссылкой на MR |
| `common` | [php-review](common/php-review/SKILL.md) | Проверить код перед слиянием |
| `common` | [change-review](common/change-review/SKILL.md) | Понять, что изменилось в проекте и чем это грозит |
| `common` | [screenshot](common/screenshot/SKILL.md) | Снять страницу в мобильной и десктопной ширине |
| `bitrix` | [bitrix-check](bitrix/bitrix-check/SKILL.md) | Проверить правку на локальной копии, сбросить кеш |
| `bitrix` | [bitrix-template](bitrix/bitrix-template/SKILL.md) | Найти действующий шаблон компонента и поправить его |
| `bitrix` | [bitrix-review](bitrix/bitrix-review/SKILL.md) | Список проверок для Битрикса, дополняет `php-review` |
| `laravel` | [laravel-check](laravel/laravel-check/SKILL.md) | Проверить правку: Pint, тесты, миграции, страницы, лог |
| `laravel` | [laravel-ddd](laravel/laravel-ddd/SKILL.md) | Куда положить код: домены, Actions, DTO, MoonShine |
| `laravel` | [laravel-strict](laravel/laravel-strict/SKILL.md) | Строгие типы и строгий режим моделей |
| `laravel` | [laravel-review](laravel/laravel-review/SKILL.md) | Список проверок для Laravel, дополняет `php-review` |

## Путь задачи

```text
/ws-start 5680711     разобрать задачу и создать ветку
/mr                   проверить, отправить ветку, создать MR
/ws-report            написать в задачу, что сделано
```

Отправка ветки, создание MR и комментарий — только после вашего согласия.

## Подключение

```bash
~/projects/zed-ide/skills/link.sh bitrix ~/projects/сайт.local
~/projects/zed-ide/skills/link.sh laravel ~/projects/магазин.local
~/projects/zed-ide/skills/link.sh off ~/projects/сайт.local      # отключить
```

Скрипт создаёт симлинки в `.claude/skills` (Claude Code) и `.agents/skills` (OpenCode) внутри проекта. Скилы самого проекта он не трогает, а при совпадении имён оставляет их. Симлинки скрыты от git через `.git/info/exclude`.

После добавления нового скила запустите скрипт ещё раз. Правки в существующих скилах видны сразу.

## Хуки

`link.sh` добавляет в `.git/hooks` две проверки. Они действуют только на этом компьютере, и для вас, и для агента. Если в проекте есть свои хуки, скрипт их не трогает.

| Хук | Что останавливает |
| --- | --- |
| `pre-commit` | Отладку (`dd`, `dump`, `var_dump`, `print_r`, `console.log`), пароли и ключи, файлы `.env`, `dbconn.php`, дампы |
| `pre-push` | Новую ветку с именем не по стандарту. Уже отправленные ветки не трогает |

- Смотрятся только добавленные строки, старый код не мешает.
- Нужную строку можно пометить комментарием `hook:ignore`.
- Обойти проверку: `git commit --no-verify`, `git push --no-verify`.
- Проверить всю ветку: `skills/common/gitlab-flow/hooks/pre-commit origin/main`.

## Стандарт веток и MR

| Что | Формат | Пример |
| --- | --- | --- |
| Ветка | `<тип>/<номер>-<описание>` | `feature/5680711-org-table-sort` |
| Ветка без номера | `<тип>/<описание>` | `feature/yandex-feed` |
| Коммит | Результат по-русски | «Таблица организаций: сортировка по колонкам» |
| Название MR | `<номер>: <результат>` | `5680711: Таблица организаций — сортировка по колонкам` |
| Описание MR | [Шаблон](common/gitlab-flow/merge_request.md) | Что сделано, как проверить, что сделать после выкладки |

Типы веток: `feature` — новое, `fix` — исправление, `hotfix` — срочное исправление на боевом сайте, `refactor` — без изменения поведения, `chore` — настройки и зависимости.

Подробности — в скиле [gitlab-flow](common/gitlab-flow/SKILL.md).

Чтобы GitLab сам подставлял шаблон в новые MR, добавьте его в основную ветку проекта:

```bash
mkdir -p .gitlab/merge_request_templates
cp ~/projects/zed-ide/skills/common/gitlab-flow/merge_request.md .gitlab/merge_request_templates/Default.md
```

## Отчёт в Worksection

```text
/ws-report 5680711                 # номер задачи
/ws-report                         # номер из имени ветки
/ws-report 5680711 <ссылка на MR>
```

Агент читает задачу, собирает сделанное из коммитов, находит MR и показывает черновик: коротко суть, ссылка на страницу dev-сайта, ссылка на MR и скриншот, если изменился внешний вид. Публикует только после согласия.

Адрес dev-сайта берётся из `AGENTS.md`, `CLAUDE.md` или `CLAUDE.local.md` проекта. Если его там нет, агент спросит.

Комментарий уходит от имени того, под кем подключён Worksection. Права для Claude Code — в [claude-settings.json](templates/claude-settings.json): чтение без вопросов, комментарии и изменение задач с подтверждением. Блок нужно добавить в `~/.claude/settings.json`.

## Регламент проекта

Скилы описывают, как работать, а факты о конкретном проекте лежат в его `AGENTS.md`. Заготовки: [для Битрикса](templates/AGENTS.bitrix.md) и [для Laravel](templates/AGENTS.laravel.md).

- Claude Code читает `CLAUDE.md`. Чтобы не вести два файла, достаточно одной строки в нём: `@AGENTS.md`.
- Laravel Boost обновляет в `AGENTS.md` только свой блок `<laravel-boost-guidelines>`. Регламент нужно писать выше него, а не внутри.

## PSR-12 в Laravel

Файлы в `src/Domains` пишутся по PSR-12. Pint по умолчанию форматирует в стиле Laravel, поэтому в проект нужно скопировать [pint.json](templates/pint.json):

```bash
cp ~/projects/zed-ide/skills/templates/pint.json ~/projects/магазин.local/
```

Pint не умеет задавать разный стиль для папок, поэтому настройка действует на весь проект. Существующий код лучше переформатировать один раз отдельным коммитом в ветке `chore/psr-12`.

## Источники

`php-review` и `change-review` написаны по мотивам [larchanka/skills](https://github.com/larchanka/skills), лицензия MIT: [LICENSE-larchanka](LICENSE-larchanka).
