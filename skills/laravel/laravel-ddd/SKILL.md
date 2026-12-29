---
name: laravel-ddd
description: Структура Laravel-проекта по доменам в src/Domains — Actions, DTO, Repositories, QueryBuilders, админка MoonShine, стиль PSR-12. Использовать при создании нового модуля, класса или блока, при переносе логики из контроллера и при вопросе, куда положить код.
---

# Домены в Laravel

Сначала посмотри соседний домен и повтори его устройство. Если проект устроен иначе, следуй проекту.

## Где что лежит

```text
src/
├── Domains/<Домен>/          # Domains\<Домен>
│   ├── Models/
│   ├── Actions/              # одно действие — один класс
│   ├── DTOs/                 # данные между слоями
│   ├── Repositories/         # выборки, которые нужны в нескольких местах
│   ├── Contracts/            # интерфейсы
│   ├── QueryBuilders/        # условия запросов: active(), sort()
│   ├── Enums/
│   ├── Requests/             # валидация HTTP
│   ├── Observers/
│   └── Moonshine/            # ресурсы и страницы админки
├── Infrastructure/           # консольные команды, логирование
└── Support/                  # общие функции и трейты
app/                          # контроллеры, провайдеры, middleware
```

Создавай только нужные папки. Большой домен делится на части: `Catalog/Product`, `Catalog/Category`.

## Правила

- **Контроллер** проверяет запрос, вызывает Action и возвращает ответ. Логики в нём нет.
- **Action** — `final readonly class` с методом `execute()`. Принимает DTO или простые значения, не знает про `Request` и `Response`. Несколько связанных записей — в `DB::transaction()`.
- **DTO** — `final readonly class` с суффиксом `Dto`, создаётся через `fromModel()` или `fromRequest()`.
- **QueryBuilder** — короткие условия запроса, которые можно соединять. Подключается в модели через `newEloquentBuilder()`.
- **Repository** — готовая выборка со связями. Интерфейс лежит в `Contracts` и связывается в `AppServiceProvider`. Для простого запроса репозиторий не нужен.
- **Другой домен** вызывается через его Action или интерфейс, а не через его таблицы.

```php
<?php

declare(strict_types=1);

namespace Domains\Shop\Actions;

use Domains\Shop\DTOs\ShopDto;
use Domains\Shop\Models\Shop;

final readonly class CreateShopAction
{
    public function execute(ShopDto $data): Shop
    {
        return Shop::query()->create([
            'name' => $data->name,
            'is_active' => $data->isActive,
        ]);
    }
}
```

## Стиль: PSR-12

Все PHP-файлы в `src/Domains` соответствуют PSR-12:

- отступ — 4 пробела, строки желательно до 120 символов, в конце файла пустая строка;
- после `<?php` — пустая строка, затем `declare(strict_types=1);`, `namespace` и `use`, между блоками по пустой строке;
- скобка `{` класса и метода — на новой строке, у `if`, `foreach` и `while` — на той же;
- у каждого свойства, константы и метода указана видимость;
- один файл — один класс, один `use` трейта на строку, одна команда на строку;
- `new Foo()` со скобками, пробелы вокруг операторов, включая точку: `'ord-' . $code`;
- нет неиспользуемых `use`.

Стиль проверяет Pint. Без `pint.json` он форматирует в стиле Laravel, который местами расходится с PSR-12, поэтому сначала проверь, что в корне проекта есть `pint.json` с `"preset": "psr12"`:

```bash
./vendor/bin/pint --test <изменённые файлы>   # проверить
./vendor/bin/pint <изменённые файлы>          # исправить
```

Если файла нет, скажи об этом пользователю и сам его не добавляй: он меняет стиль всего проекта. Код, которого правка не касается, не переформатируй.

## Тесты

На новый Action нужен тест в `tests/Domains` или `tests/Feature`, смотря как принято рядом.
