# Developer — canonical design

[Original in Russian](developer_reference.ru.md)

POL-C, REVIEW. The main reference is the Developer in `assets/ui/main_menu_hero.webp`, a young, nervous developer in a warm orange hoodie with tousled dark-brown hair, dark glasses, and a dark undershirt. The in-game sprite simplifies this design into pixel art. The HUD retains the same clothes and face.

## Flat-art palette

| Element | Hex | Usage |
| --- | --- | --- |
| Hoodie | `#cf7138` | Main orange body |
| Hoodie highlight | `#f29a50` | Sleeves and hood edge |
| Hoodie shadow | `#8d452b` | Hood and folds |
| Drawstrings | `#f2c076` | Warm light accents |
| Shirt / trousers | `#252a38` | Small dark areas |
| Hair | `#332735` | Dark brown with an uneven top edge |
| Skin | `#e2a577` | Base face tone |
| Glasses | `#202b3b` | Dark frame with two distinct lenses and a bridge |

The silhouette has a bulky hooded top, a dark lower half, a large head, hair, and glasses. The HUD frame is round. The 32×32 sprite uses a stepped pixel approximation. The face can look calm, tense, surprised, or angry. The character's identity and clothes stay consistent across expressions. Anger Meter and emotion badge colors indicate the threat level without recoloring the outfit.

Main menu and result WebP illustrations use the same orange outfit with artistic lighting. The colors need not match the pixel palette bit for bit. Cool nighttime lighting is appropriate for SESSION EXPIRED provided the hoodie still reads as orange. Blue outerwear is outside the character design.

## Representations

- `game/round/developer_portrait.gd` defines the HUD palette and drawing, with one outfit for all five levels and six short reactions.
- `assets/sprites/gameplay_atlas.svg` groups `developer`, `developer-walk`, `developer-alert`, and `developer-alert-walk` use the same palette, glasses, hood, and drawstrings in every frame. Keep the 32×32 region and frame positions.
- `assets/ui/main_menu_hero.webp` is the primary art reference.
- `assets/ui/result_{win,perfect,captured,containment,expired}.webp` were all checked. The outfit already matches the reference.
- The retained earlier source `assets/ui/main_menu_splash.svg` also follows the palette. `main_menu_winter.svg` contains only the winter environment. The older `result_*.svg` files depict AI without the Developer.

To check all HUD combinations, run `godot --path . --script res://tests/ui_preview.gd -- --character --capture`. The 5 levels × 7 expressions sheet is at `build/pol-c-character-review/screenshots/developer_reference_960x540.png`. Use the main menu and this document together for new artwork. Vary pose and expression while keeping the outfit, hair, and glasses.

Codex created the original palette, portrait geometry, and SVG edits for the project. The MIT license in `LICENSE` applies. WebP provenance is documented in `assets/ui/LICENSES.md` and `result_art.md`.
