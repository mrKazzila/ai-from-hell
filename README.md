# ai-from-hell
Event Game for The Cloud9 × JetBrains Global Hackathon.

## Техническая база

- Godot 4.7.2 stable, стандартная редакция без .NET (`4.7.2.stable.official.ed1daf0bf`).
- Export templates той же версии: `4.7.2.stable`.
- [Официальный архив Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/). Установите стандартную сборку Godot и соответствующие export templates; в редакторе templates можно установить через `Editor → Manage Export Templates → Download and Install`.

## Открытие и импорт

Команды выполняются из корня репозитория:

```bash
godot --version
godot --editor --path .
godot --headless --path . --editor --import
```

Вывод `godot --version` должен соответствовать закреплённому Godot 4.7.2 stable. Импортируйте проект перед первым запуском headless-тестов, чтобы Godot зарегистрировал скриптовые классы.

## Запуск и тесты

```bash
# Запуск стартовой сцены App
godot --path .

# Headless-тесты ввода, взаимодействий, Sandbox, устройства и физики
godot --headless --path . --script res://tests/runner.gd
```

Runner печатает результат каждой проверки с `actual` и `expected`, суммарный отчёт и возвращает ненулевой код при ошибках.

### Текущий играбельный срез: M1-01–M1-05 (передан на REVIEW)

- Стартовая сцена показывает четыре зоны на одной Graybox-карте. AI начинает внутри Sandbox; двигайтесь WASD или стрелками к подсвечиваемому выходу внутри клетки и нажмите E.
- После побега цель меняется на `Enrage the Developer`, управление становится свободным; стены и мебель блокируют движение.
- Рядом с тестовым устройством нажмите E: устройство меняет визуальный статус с `OFFLINE` на `ONLINE`. Space в этом срезе не включает Mimic.
- Движение внутри стартовой клетки ограничено её границами; если основная точка выхода занята, используется проверенная запасная точка.
- Это ранний срез: нет лимитов Sandbox, повторного входа, Mimic, диверсий, NPC и навигации M1-06; полные AC и Gate M1 не считаются принятыми.
- Runner проверяет выбор ближайшей доступной цели, фильтрацию зоны и действия, однократность намерения, побег и fallback, ответ устройства, а также существующие маршруты и коллизии.

## Web-сборка и ручной smoke-тест

Для экспорта установите export templates `4.7.2.stable` той же версии, что и Godot. Preset `Web` использует Compatibility renderer, выключенные threads и исключает `tests/runner.gd` и локальные артефакты `build/` из PCK.

```bash
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

Откройте `http://127.0.0.1:8000/` в настольном браузере и проверьте перемещение с помощью WASD или стрелок, подсказку и побег по E, затем E у тестового устройства (статус `ONLINE`); Space не должен активировать устройство. Не открывайте `index.html` напрямую через `file://`. Остановите HTTP-сервер сочетанием `Ctrl+C`; экспортированные файлы находятся в игнорируемом Git каталоге `build/web/`.

## CI

Workflow `.github/workflows/ci.yml` закрепляет Godot `4.7.2.stable.official.ed1daf0bf`, затем импортирует проект и запускает headless runner. Локальный эквивалент CI:

```bash
godot --version
godot --headless --path . --editor --import
godot --headless --path . --script res://tests/runner.gd
```

Для экспорта Web дополнительно нужны export templates `4.7.2.stable`; CI проверки импорта и runner их не используют.

## Лицензия

В корне репозитория зафиксирована MIT License; полный текст и copyright notice находятся в [LICENSE](LICENSE).

## Проверки Gate M0

- **Godot и Rider:** откройте проект в Godot `4.7.2` и JetBrains Rider. Headless-импорт и запуск сцены проверяют проект технически, но не заменяют открытие проекта в GUI этих приложений.
- **Headless runner:** выполните импорт и команду тестов выше; runner должен сообщить результаты с `actual` / `expected` и завершиться с `failures=0`. При ошибках он обязан вернуть ненулевой код.
- **Web и управление:** экспортируйте сборку, раздайте `build/web/` через локальный HTTP-сервер и проверьте в настольном браузере, что стартовая сцена появляется после загрузки и персонаж перемещается WASD или стрелками. HTTP 200 для файлов экспорта сам по себе не подтверждает запуск сцены или работу ввода.
- **CI:** проверьте результат workflow в GitHub Actions. Успешные локальные команды импорта и runner являются локальным эквивалентом проверок workflow, но не доказывают запуск workflow на GitHub.
