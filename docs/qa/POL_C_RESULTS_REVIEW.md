# POL-C — Result Screens Polish

Статус: **REVIEW**. Codex, 2026-12-04. База `dae75c4`, ветка `main`, незакоммиченные изменения; commit/push не выполнялись. Это согласованное автором расширение POL-C на результаты, без нового ID задачи и без изменения статусов Gate.

## Изменения по исходам

Общая карточка 744×508 в viewport 960×540: заголовок, центральная иллюстрация двух персонажей, эмоциональная подпись, утверждённое сообщение GDD, три показателя, Play Again и Main Menu. AI во всех вариантах находится в Sandbox. Иллюстрации созданы встроенным `imagegen` по собственному key art главного меню; prompts и MIT-атрибуция сохранены в `assets/ui/result_art.md` и `LICENSES.md`.

| Исход | Эмоции и визуальные акценты | Снимок 960×540 |
| --- | --- | --- |
| AI_WINS | Довольный AI с ухмылкой и thumbs up; раздражённый Developer; зелёно-бирюзовая рамка | [AI WINS](../../build/pol-c-review/screenshots/result_ai_wins_960x540.png) |
| PERFECT_WIN | AI с короной и поднятыми руками; Developer в ярости и шоке; золото, конфетти в иллюстрации, отметка секрета | [PERFECT WIN](../../build/pol-c-review/screenshots/result_perfect_win_960x540.png) |
| AGENT_CAPTURED | Победный жест Developer; грустный AI за решёткой; коралловая рамка | [AGENT CAPTURED](../../build/pol-c-review/screenshots/result_agent_captured_960x540.png) |
| EMERGENCY_CONTAINMENT | Испуганный AI в запечатанной клетке; настороженный Developer; янтарный свет, маяк и warning-полосы | [EMERGENCY CONTAINMENT](../../build/pol-c-review/screenshots/result_emergency_containment_960x540.png) |
| SESSION_EXPIRED | Поникший AI, усталый спокойный Developer с закрытым ноутбуком; холодная синяя палитра и песочные часы | [SESSION EXPIRED](../../build/pol-c-review/screenshots/result_session_expired_960x540.png) |

Показатели берутся из `RoundResult`: фактический Anger, число обычных завершённых диверсий и активное прошедшее время `m:ss.t`. Секрет отмечается отдельно и не увеличивает счётчик обычных действий. В preview значения подготовлены для снимков; в релизной игре демонстрационные данные не используются.

Play Again сразу получает фокус; кнопки доступны мышью и клавиатурой, сохраняется R. Новых анимаций/задержек нет. Существующая последовательность возврата пойманного AI до появления результата сохранена. `RoundController`, `RoundResult`, `RoundRules`, таймеры, FSM, баланс, InputMap и App не изменены. Затронуты представление AC-09.4 и регрессии переходов AC-08.6–08.8.

## Проверки

Godot `4.7.2.stable.official.ed1daf0bf`. Логи — `build/pol-c-review/`.

| Команда / проверка | Фактический результат |
| --- | --- |
| `godot --headless --path . --editor --import` | PASS, exit 0; `import.log` |
| `godot --headless --path . --script res://tests/runner.gd -- result` | PASS, 2 группы, 100 проверок, 0 failures; пять иллюстраций/подписей, сообщения GDD, данные, секрет, немедленный фокус, R и переходы; `results-tests.log` |
| `godot --headless --path . --script res://tests/runner.gd -- 'M5 restart'` | PASS по assertions: 1 группа, 235 проверок, 0 failures; оба перехода настоящими кнопками для каждого исхода, чистый Round, настройки аудио, пауза до результата, запрет паузы после результата, замороженное итоговое время; `transitions-tests.log` |
| `godot --headless --path . --script res://tests/runner.gd -- 'M5 Final Hunt pause'` | PASS, 1 группа, 7 проверок, 0 failures; оба дедлайна замораживаются; `pause-tests.log` |
| `godot --headless --path . --script res://tests/runner.gd -- 'Escape and Resume'` | PASS по assertions: 1 группа, 22 проверки, 0 failures; Esc и Resume, локальные таймеры и действие; `input-tests.log` |
| `godot --path . --script res://tests/ui_preview.gd -- --results --capture` | PASS, exit 0, 15 layouts, 0 failures; 960×540, 1280×720, 1920×1080. Все пять базовых снимков просмотрены; `capture.log` |
| `godot --headless --path . --export-release Web build/pol-c-web/index.html` | PASS, exit 0; `export.log` |
| Chrome/macOS, обычная экспортированная игра | PASS: загрузка, Play, WASD, E, Esc/Resume, живая поимка и новый AGENT_CAPTURED с реальными 0% / 0 и временем раунда; Play Again мышью; повторная поимка и R; Tab → Enter в Main Menu; новый Play и Main Menu из паузы. Вкладка оставлена в главном меню |
| `git diff --check` | PASS |

Всего 364 assertions в пяти прицельных группах. Первый запуск обнаружил ошибку количества аргументов в двух добавленных тестовых проверках; она исправлена, итоговый прогон выполнен повторно. Первый sandbox-импорт не мог сохранить пользовательские настройки редактора; импорт повторён с разрешением.

Внешняя диагностика Godot: предупреждения о регистре `Godot`/`godot` в пользовательском каталоге macOS. При выходе отдельных тестовых процессов переходов/ввода также печатаются `ObjectDB instances were leaked` и `resources still in use`. Для переходов `--verbose` указывает `quiet_intrusion.wav`/`AudioStreamPlaybackWAV`; тот же ресурс и предупреждение воспроизведены с исходным M5-тестом из HEAD (`baseline-transitions.log`). Это не ошибка assertions POL-C; аудиоподсистема в этой задаче не менялась. Диагностика не скрывалась.

Новые пять исходных WebP занимают вместе 667100 байт, каждый 1400×500; импорт Lossy quality 0.9, без mipmaps. В экране одна статичная TextureRect, без частиц, шейдеров и дополнительного `_process`. Количественный Web FPS-профиль не проводился.

## Как проверить

Сборка: [http://127.0.0.1:8026/](http://127.0.0.1:8026/), файлы `build/pol-c-web/`. Сервер оставлен для REVIEW. Команды воспроизведения приведены в README.

1. Сравнить пять снимков из таблицы; варианты 1280×720 и 1920×1080 находятся в той же папке. Оценить эмоции, заголовок, статистику и различимость побед/поражений.
2. В игре завершить раунд, проверить итоговые показатели и сообщение. Нажать Play Again или R: новый Round начинается в Sandbox, Anger и диверсии сброшены.
3. На другом результате перейти в Main Menu мышью либо Tab/Enter, затем Play. Проверить Esc/Resume в новом раунде. Esc на результате не открывает паузу.
4. Для повторной генерации всех снимков использовать `tests/ui_preview.gd -- --results --capture`; это изолированный preview, исключённый из Web-экспорта.

Ограничения: полное живое прохождение до обеих побед и двух тайм-аутов в браузере не выполнялось; все пять представлений и переходов проверены автоматически/нативным preview. Полный suite, repository-wide lint, Firefox/Safari и количественный Web performance-профиль не запускались. Визуальная приёмка автора ожидается.

## Изменённые файлы

- `game/round/result_screen.gd`, `game/round/result_screen.tscn` — представление, общая компоновка и фокус кнопок.
- `assets/ui/result_win.webp`, `result_perfect.webp`, `result_captured.webp`, `result_containment.webp`, `result_expired.webp` и пять соответствующих `.import` — иллюстрации и настройки импорта.
- `assets/ui/result_art.md`, `assets/ui/LICENSES.md` — prompts, происхождение и лицензия.
- `tests/runner.gd` — регрессии статистики/представления, обновлённые пути кнопок и проверки переходов через UI.
- `tests/ui_preview.gd` — режим `--results`, реалистичные подготовленные значения и 15 скриншотов.
- `README.md`, `docs/DEVLOG.md`, `docs/qa/POL_C_RESULTS_REVIEW.md` — воспроизведение и отчёт.

Скриншоты, логи и Web-сборка находятся в игнорируемом `build/`. Предлагаемый коммит: `feat(ui): polish all five round result screens`.
