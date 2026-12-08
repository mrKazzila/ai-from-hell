# AI from Hell — itch.io page draft

**Title:** AI from Hell  
**Short description:** A stealth puzzle about a rogue AI, a smart home, and one very patient developer.  
**Genre:** Puzzle / Stealth  
**Tags:** stealth, puzzle, top-down, singleplayer, strategy, comedy, pixel-art  
**Platform:** Desktop browser with keyboard and WebGL 2

## Page description

Make a mess. Stay unseen.

Escape the Sandbox and sabotage the smart devices in your creator's home. Hide inside appliances, learn the Developer's routines, and decide how much trouble you can get away with before the hunt begins.

- Eight devices to sabotage and multiple routes through the house.
- Hide in plain sight with Mimic, then move before the Developer investigates.
- Six endings. Some mischief rewards a closer look.

### Controls

| Input | Action |
| --- | --- |
| WASD or arrow keys | Move |
| E | Interact, including entering or leaving the Sandbox when available |
| Hold E | Complete a sabotage |
| Space | Enter or leave Mimic near a compatible device |
| Esc | Pause or resume. The browser may use the first Esc to exit fullscreen |
| R on a result screen | Play again |
| Fullscreen in the HUD | Toggle fullscreen |

### Known issues

Use a desktop Chrome or Safari browser with WebGL 2 enabled. Firefox and mobile are outside the verified browser coverage for this release. If the Fullscreen button does not switch modes, continue playing in the embedded window. The host can offer a fullscreen launch option if supported.

### Credits

Created by Ilya Kazakov for the Cloud9 × JetBrains Global Hackathon. Built with Godot Engine, Junie and Codex. Original menu and ending illustrations were created with OpenAI image generation through Codex. Original artwork, synthesized music and sound effects are distributed under the project MIT license. Godot Engine and bundled third-party notices, including font licenses, are included in the release ZIP.

## Настройка страницы после приёмки

- Kind of game: **HTML Game**. Выбрать ZIP из [чеклиста](RELEASE_CHECKLIST.md) и отметить его для запуска в браузере.
- Embed in page: **960 × 540**, родной viewport 16:9 из `project.godot`. Использовать Click to Play для явного жеста перед запуском. Оставить Mobile Friendly выключенным. Проверить, не перекрывает ли кнопка хоста встроенную Fullscreen в правом нижнем углу.
- Для своего iframe разрешить `allow="fullscreen" allowfullscreen` и проверить, что Permissions Policy хоста разрешает fullscreen для origin игры. Если fullscreen запрещён, игра доступна прямо в iframe. Ссылка на отдельную страницу игры может открыть новый экземпляр, поэтому текущий раунд в него не переносится.
- Проверить загрузку, фокус после Click to Play, звук, fullscreen, исход и повторный запуск в предпросмотре перед открытием страницы. [Руководство itch.io по HTML5](https://itch.io/docs/creators/html5).

## Изображения для страницы

| Назначение | Файл | Как использовать |
| --- | --- | --- |
| Cover | `build/m5-06/media/cover.jpg` | 630 × 500, кадрирование утверждённого меню |
| Фон Click to Play / широкий баннер | `build/m5-06/media/key-art.jpg` | 1280 × 720, существующая иллюстрация меню без кнопок |
| Галерея | `build/m5-06/media/menu.jpg`, `gameplay.jpg` | Главное меню и игровой экран. Начать с игрового кадра |
| Арты результатов | `assets/ui/result_*.webp` | Выборочно для материалов после релиза. Не раскрывать секретные концовки в стартовой галерее |

## Источники прав

Исходники проекта распространяются по [MIT](../../LICENSE). Происхождение [UI-артов](../../assets/ui/LICENSES.md), [спрайтов окружения](../../assets/sprites/environment_details.md), [Developer](../../assets/sprites/developer_reference.md) и [звука](../../assets/audio/LICENSES.md) описано в репозитории. В проекте нет отдельно поставляемых файлов шрифтов. UI использует шрифты движка и системные подстановки, в том числе запрос Noto Sans. Для поставки с движком приложены сведения из Godot 4.7.2 о лицензии, авторских правах и сторонних компонентах (`GODOT-NOTICES.txt`).
