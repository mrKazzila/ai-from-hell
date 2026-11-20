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

Вывод `godot --version` должен соответствовать закреплённому Godot 4.7.2 stable. Стартовая сцена пока не создана: запуск игрового окна появится в задаче M0-02. Тестовый runner будет добавлен отдельно в M0-03.
