---
name: laravel-strict
description: Строгая типизация и строгий режим моделей Eloquent в Laravel. Использовать при создании PHP-файлов и моделей, при ошибках LazyLoadingViolationException, MissingAttributeException, MassAssignmentException и TypeError, при поиске N+1.
---

# Строгие типы и строгие модели

## Типы

- Новый PHP-файл начинается с `declare(strict_types=1);`. В существующий добавлять, только если проверены все вызовы в файле.
- Типы указаны у параметров, свойств и результата. `mixed` — только когда иначе нельзя.
- Состав массивов и коллекций описан в PHPDoc: `@return Collection<int, Product>`.
- Данные из запроса, базы и внешних сервисов приводятся к типу на входе: `(int)`, `casts()`, DTO.

## Модели

Строгий режим включается один раз в `AppServiceProvider::boot()`. Это метод модели: трейта `ShouldBeStrict` в Laravel нет.

```php
Model::shouldBeStrict(! app()->isProduction());
```

| Исключение | Причина | Что делать |
| --- | --- | --- |
| `LazyLoadingViolationException` | Связь не загружена заранее, это N+1 | `with()` в запросе или `loadMissing()` для готовой модели |
| `MissingAttributeException` | Поле не выбрано в `select()` или его нет | Добавить поле в выборку, проверить опечатку |
| `MassAssignmentException` | Поля нет в `$fillable` | Добавить в `$fillable`, если его можно менять массово |

- Не отключать строгий режим, чтобы убрать ошибку.
- На боевом сервере режим выключен, поэтому N+1 там не даст ошибки, а только замедлит сайт. Искать его нужно локально и в тестах.
