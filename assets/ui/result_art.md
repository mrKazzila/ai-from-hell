# Result screens — POL-C characters

[Original in Russian](result_art.ru.md)

Original illustrations for AI from Hell, created by Codex with built-in OpenAI `imagegen` on 2026-12-04. The project's own `main_menu_hero.webp` was the only reference, supplying AI and Developer identities, palette, and art style. No third-party game artwork was used. The project MIT license applies. See `LICENSES.md`.

ImageMagick converted five 2098×749 PNG sources to `result_{win,perfect,captured,containment,expired}.webp` at 1400×500, quality 88, without cropping. The original WebPs total 667100 bytes. Godot imports them as Lossy at quality 0.9 without mipmaps. The screen uses one static texture and does not add particles, shaders, gameplay timers, or delays before buttons work. Older SVGs remain in the project and the screen does not load them.

AI appears in the Sandbox in all illustrations per GDD §11. Titles, GDD messages, additional emotional subtitles, statistics, the secret badge, and buttons are separate native Controls. The preview uses prepared data. During ordinary play the game passes the final `RoundResult`.

## Shared part of the exact prompt

Reference image is the game's existing main menu, use ONLY as character identity and rendering style reference. Create one original premium casual cartoon game RESULT illustration, wide landscape aspect ratio approximately 2.8:1, no text, no letters, no numbers, no buttons, no UI. Two very large expressive characters filling the width with huge readable faces: LEFT luminous cyan round digital ghost AI, tiny pixel horns, white big eyes, translucent blue arms, RIGHT young programmer tousled dark brown hair, round black glasses, orange hoodie. Same sculpted painterly 3D casual rendering and expressive acting as reference. AI must visibly be INSIDE a small futuristic Sandbox cage on a desktop, cyan rounded containment frame with a few transparent glass panels and thin glowing vertical bars that do not obscure his face. Show upper bodies and gestures. Cozy home office simplified background, midnight navy edges for integration. Center composition with clean silhouette, strong readable gestures and emotions, no extra characters. Scene must be easy to read at 660 by 224 display pixels.

## Prompt additions by outcome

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

The [character reference](../sprites/developer_reference.md) defines the Developer's canonical outfit and palette. He wears the orange hoodie in all five current WebP files. Keep this outfit in future revisions regardless of expression or lighting.

## SECRET / PERFECT — 2026-12-08

Built-in imagegen created the new original artwork. The project's `main_menu_hero.webp` and `result_win.webp` served as references for SECRET. `main_menu_hero.webp` and the previous `result_perfect.webp` served as references for PERFECT. ImageMagick resized the 2098×749 PNG outputs to 1400×500 WebP at quality 88. The results are in `assets/ui/result_secret.webp` and `assets/ui/result_perfect.webp` under the project MIT license. The other result images were retained.

SECRET prompt:

Create an original SECRET WIN result illustration for this exact game. References define canonical characters and rendering. Wide landscape 2.8:1, no text/UI. Same polished sculpted painterly cartoon rendering, navy edges, cozy office. Large cyan luminous round ghost AI with voxel horns INSIDE transparent cyan Sandbox cage on LEFT, sly wink and finger to lips, smug subtle grin. RIGHT same young developer, tousled brown hair, round black glasses, ORANGE BROWN HOODIE, irritated puzzled raised eyebrow, looking at small router held in hand, other hand scratching head. Router modest violet LEDs; cyan and violet lighting accents, secret trick atmosphere, restrained celebration, no crown or confetti. Readable full faces and hands at 660x226. Preserve reference identity and proportion.

PERFECT prompt:

Create redesigned original PERFECT WIN illustration for this exact game. References define exact character identities and sculpted painterly cartoon rendering. Wide 2.8:1 panoramic artwork no text/UI. Complete chaos, most spectacular ending. Cyan round digital ghost with voxel horns INSIDE transparent cyan Sandbox cage at left, leaning back smugly laughing, arms triumphantly wide, small golden crown. Same Developer orange-brown hoodie, tousled brown hair, round black glasses on right, comically collapsed forward on desk, head in one hand, other arm thrown outward in shocked despair, glasses askew and mouth agape. Composition DIFFERENT from reference perfect: medium wider view showing ruined workstation between and behind them: broken tilted monitor glowing magenta glitch, overflowing coffee machine and spilled mug, rogue robot vacuum dragging paper, sparking speaker and small router. Faces still very large and readable at 660x226. Gold celebratory rim light and a few confetti with cyan purple accents, dark navy edges. Not fire, not injury. Preserve recognizable canonical characters; layered cinematic chaos and maximum smug AI triumph.

### SECRET WIN mug correction

Following feedback from the project owner, built-in imagegen redrew just the mug. Its handle now attaches to the cylindrical side wall at two points. The reference was `result_secret.webp`. The integrated asset remains 1400×500 WebP at quality 88.

Prompt: Localized correction to this exact illustration. ONLY redraw the overturned striped ceramic coffee mug near the bottom right, in front of the orange hoodie. Its current handle wrongly appears attached to the circular bottom. Correct the physical geometry: mug lies on its side, open rim facing lower-left; a normal C-shaped ceramic handle must attach at TWO points along the CYLINDRICAL SIDE WALL, one near the rim and one toward the base, never attached to the flat bottom. Orient the handle visibly upward toward the viewer so its two side-wall joins are unmistakable. Preserve striped purple cream ceramic design, spilled coffee, lighting, position and approximate size. Remove the old wrong handle. Keep ALL other pixels/composition as unchanged as possible: characters, faces, fingers, router, cage, room, colors, framing. Same wide 2.8:1 aspect ratio. No text.
