# SECRET WIN / PERFECT WIN

Статус: **REVIEW**, 2026-12-08. Ветка main, база `16f36d2`, незакоммиченные изменения. Связанные задачи M3-06 / M4-06 / M5-02; AC-04.9, AC-08.2/5/7/8, E2E-02/11. Gate не принят.

## Логика

- AI WINS: порог 100%, без секрета, добровольный вход до дедлайнов.
- SECRET WIN: 115%, секрет, 7/8 обычных диверсий, добровольный вход до дедлайнов.
- PERFECT WIN: 115%, секрет, 8/8 обычных диверсий, добровольный вход до дедлайнов.
- Приоритет: Session Expired → Emergency Containment → Agent Captured → Perfect → Secret → AI Wins.
- RoundController передаёт фактический обычный счётчик в RoundRules. UI получает зафиксированный RoundResult; секрет не входит в число обычных действий. Enum SECRET_WIN добавлен в конец, прежние значения сохранены. Звук нового результата относится к WIN.
- Награды, повторное начисление, 25-секундная охота, глобальный дедлайн и NPC не изменены.

## Дизайн и артефакты

Новые оригинальные imagegen-иллюстрации используют собственный Main Menu и существующие результаты как референсы. Developer сохраняет оранжевое худи, волосы и круглые очки; AI остаётся внутри Sandbox. SECRET — хитрый жест, подмигивание и роутер; PERFECT — торжество и комичный крах на фоне нескольких диверсий.

Заголовки: SECRET WIN! / PERFECT WIN!. Подписи: “A little secret. A big headache.” / “Every system. Maximum chaos.” Общая карточка, тема, фокус Play Again, мышь/клавиатура и реальные показатели сохранены.

- Сборка: `build/secret-perfect-web/index.html`.
- Сравнение рядом: `build/secret-perfect-review/comparison.png`.
- Отдельные снимки всех шести исходов в 960×540, 1280×720, 1920×1080: `build/secret-perfect-review/screenshots/`.
- Снимки являются preview с явно подготовленными данными, а не доказательством ручного прохождения. В игре данные приходят только из RoundResult.
- Происхождение, лицензия и точные prompts: `assets/ui/result_art.md`, `assets/ui/LICENSES.md`.

## Проверка автором

Запуск: `python3 -m http.server 8034 --bind 127.0.0.1 --directory build/secret-perfect-web`, открыть `http://127.0.0.1:8034/`.

1. Набрать 100%, без секрета вернуться — AI WINS.
2. Оставить Television невыполненным, выполнить остальные семь, затем Dial Up и вернуться до дедлайнов — SECRET WIN!, 115%, 7 и отметка секрета.
3. Выполнить все восемь плюс Dial Up и вернуться — PERFECT WIN!, 115%, 8 и отметка секрета.
4. Проверить Play Again клавиатурой/R и Main Menu мышью, чистое начало следующего раунда.
5. Сравнить читаемость иллюстраций и текста в браузере. Полный ручной playtest с NPC остаётся за автором.

## Изменённые файлы этой итерации

- `game/round/round_result.gd`, `round_rules.gd`, `round.gd`, `result_screen.gd`.
- `assets/ui/result_secret.webp`, его `.import`, `result_perfect.webp`, `result_art.md`, `LICENSES.md`.
- `tests/runner.gd`, `tests/ui_preview.gd`.
- `README.md`, `docs/GDD.md`, `MVP.md`, `ARCHITECTURE.md`, `ROADMAP.md`, `DEVLOG.md`.
- `docs/qa/PERFECT_WIN_BALANCE_REVIEW.md`, этот отчёт.

Входящие изменения runner и DEVLOG сохранены; существующий тест матрицы порядков адаптирован под SECRET WIN. Входящий `docs/qa/PLAYTEST.md` не изменялся. Коммитов нет.

## Проверки

- Godot import — PASS, exit 0.
- Web export — PASS, exit 0, `build/secret-perfect-web/`.
- Графический `tests/ui_preview.gd -- --results --capture` — PASS: все 6 исходов × 3 разрешения, `UI layouts: failures=0`. При завершении preview Godot сообщает о 4 ObjectDB instances / 1 resource; это не ошибка границ компоновки.
- `tests/runner.gd -- 'perfect win'` — PASS, 2 группы, 105 проверок: матрица порядков и реальный каталог при 7/8 и 8/8, секрет, добровольный возврат.
- Браузерный smoke — NOT RUN: CUA вернул `Browser is not available: chrome`, список доступных браузеров пуст. Полный ручной playtest не проводился.
- Локальные предупреждения Godot о регистре `Library/Application Support/Godot` относятся к установленному окружению.
- `git diff --check` — PASS.

Полный runner исходного HEAD `16f36d2` в отдельной копии: 111 групп, 2323 проверки, 13 ошибок. Ошибки: две остановки NPC возле патрульных точек; два несовпадения координат Work PC; два сбоя переселения/HUD после истечения Sandbox; пять проверок обнаружения/расследования; две проверки возврата NPC к Work. Лог: `build/secret-perfect-review/baseline-tests.log`. Несвязанные механики не исправлялись в этой итерации.

Итоговый полный runner — **FAIL**, exit 1: 112 групп, 2637 проверок, 13 ошибок. Список и значения actual/expected всех 13 ошибок точно совпадают с исходным HEAD (сравнены с учётом повторов). Новые сценарии побед, представления, WIN audio и Restart/Main Menu для шести исходов прошли. Лог: `build/secret-perfect-review/tests.log`. Это не означает зелёный полный runner; существующие сбои остаются ограничением приёмки.

Локальный HTTP-сервер оставлен на порту 8034 для REVIEW. Коммит не выполнялся.
