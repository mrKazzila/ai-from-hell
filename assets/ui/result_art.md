# Result screens — персонажи POL-C

Оригинальные иллюстрации для AI from Hell, созданы Codex через встроенный `imagegen` OpenAI 2026-12-04. Единственный референс — собственный `main_menu_hero.webp`: идентичность AI и Developer, палитра и пластика иллюстрации. Сторонние игровые изображения не использовались. Лицензия — MIT проекта, см. `LICENSES.md`.

Пять исходников 2098×749 PNG преобразованы ImageMagick в `result_{win,perfect,captured,containment,expired}.webp`, 1400×500, quality 88, без кадрирования. Совокупный размер исходных WebP — 667100 байт. Импорт Godot: Lossy, quality 0.9, без mipmaps. В экране одна неподвижная текстура; нет частиц, шейдеров, игровых таймеров или задержки доступа к кнопкам. Старые SVG сохранены, но экран их не загружает.

AI на всех иллюстрациях находится в Sandbox согласно GDD §11. Заголовки, сообщения GDD, дополнительные эмоциональные подписи, статистика, отметка секрета и кнопки — отдельные нативные Control. Preview использует подготовленные данные; обычная игра передаёт финальный `RoundResult`.

## Общая часть точного prompt

Reference image is the game's existing main menu, use ONLY as character identity and rendering style reference. Create one original premium casual cartoon game RESULT illustration, wide landscape aspect ratio approximately 2.8:1, no text, no letters, no numbers, no buttons, no UI. Two very large expressive characters filling the width with huge readable faces: LEFT luminous cyan round digital ghost AI, tiny pixel horns, white big eyes, translucent blue arms, RIGHT young programmer tousled dark brown hair, round black glasses, orange hoodie. Same sculpted painterly 3D casual rendering and expressive acting as reference. AI must visibly be INSIDE a small futuristic Sandbox cage on a desktop, cyan rounded containment frame with a few transparent glass panels and thin glowing vertical bars that do not obscure his face. Show upper bodies and gestures. Cozy home office simplified background, midnight navy edges for integration. Center composition with clean silhouette, strong readable gestures and emotions, no extra characters. Scene must be easy to read at 660 by 224 display pixels.

## Дополнения к prompt по исходам

`result_win.webp`:

Outcome AI_WINS: AI is smugly pleased, cheeky sideways grin, relaxed leaning on cage rail, giving a little thumbs up. Developer is visibly irritated, clenched teeth, one hand on hip other rubbing temple, a tilted coffee cup nearby. Bright cyan/teal lighting, small warm coral accent on Developer, a few joyful digital sparks. Funny victory, not huge celebration. Keep both faces entirely in frame.

`result_perfect.webp`:

Outcome PERFECT_WIN: AI triumphantly laughing, both arms up, wearing a small luminous gold crown INSIDE Sandbox cage, gold confetti and cyan pixel stars, spectacular golden rim lighting and gold/cyan celebratory mood. Developer in comical absolute rage and shock, hair disheveled, mouth wide open, hands grabbing his hair, glasses askew. Maximal comic celebration clearly different from a normal win.

`result_captured.webp`:

Outcome AGENT_CAPTURED: Developer victoriously smiling, raised fist in triumph, confidently resting his other hand on top of a CLOSED portable Sandbox cage containing the AI. AI slumped dejectedly behind thin cyan bars, big sad eyes and hands gripping bars, tiny horns drooping. Coral-red loss lighting, subtle cyan blue of ghost, cheerful developer versus visibly caught unhappy AI. Funny not cruel.

`result_containment.webp`:

Outcome EMERGENCY_CONTAINMENT: AI alarmed and tense INSIDE a sealed amber-lit Sandbox cage, palms against glass, wide worried eyes, shoulders hunched. Developer on right startled and tense, eyes wide with one hand hovering over big physical emergency shutoff lever, other raised shielding face from amber light. Clear warning mood with amber/orange hazard stripes on cage base, red warning beacon. No confetti. Dark navy office, dramatic amber lighting.

`result_expired.webp`:

Outcome SESSION_EXPIRED: quiet cool desaturated blue late night office, AI INSIDE powered-down Sandbox cage, slumped disappointed, chin resting on hands on cage rim, sad lowered eyelids. Developer on right calm, tired and emotionally distinct, drooping shoulders yawning with one hand rubbing eyes, holding a CLOSED laptop under arm, finished for the night. Small simple hourglass with sand all in bottom on desk. Cold steel blue lighting, soft violet highlights, quiet missed opportunity, no red alarm, no celebration.

Каноничный костюм и палитра Developer: [character reference](../sprites/developer_reference.md). Во всех пяти актуальных WebP — оранжевое худи; при будущих изменениях сохранять этот костюм независимо от эмоции и освещения.
