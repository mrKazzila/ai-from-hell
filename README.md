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

# Headless-тесты управления и движения
godot --headless --path . --script res://tests/runner.gd
```

Runner печатает результат каждой проверки с `actual` и `expected`, суммарный отчёт и возвращает ненулевой код при ошибках.

## Web-сборка и ручной smoke-тест

Для экспорта установите export templates `4.7.2.stable` той же версии, что и Godot. Preset `Web` использует Compatibility renderer, выключенные threads и исключает `tests/runner.gd` из игры.

```bash
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

Откройте `http://127.0.0.1:8000/` в настольном браузере и проверьте перемещение с помощью WASD или стрелок. Не открывайте `index.html` напрямую через `file://`. Остановите HTTP-сервер сочетанием `Ctrl+C`; экспортированные файлы находятся в игнорируемом Git каталоге `build/web/`.

## CI

Workflow `.github/workflows/ci.yml` закрепляет Godot `4.7.2.stable.official.ed1daf0bf`, затем импортирует проект и запускает headless runner. Локальный эквивалент CI:

```bash
godot --version
godot --headless --path . --editor --import
godot --headless --path . --script res://tests/runner.gd
```

Для экспорта Web дополнительно нужны export templates `4.7.2.stable`; CI проверки импорта и runner их не используют.
