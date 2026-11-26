# Pantry Plan logo and app icon

A fork set beside a plate, the way a table is laid, makes the P of Pantry Plan. This is concept B ("Place Setting"), chosen and polished on November 26, 2026.

| File | Use |
|---|---|
| `pantry-plan-app-icon-1024.png` | The iOS app icon. 1024 × 1024, opaque (no alpha), sRGB, square. iOS rounds the corners. |
| `pantry-plan-app-icon-dark-1024.png` | Optional dark-appearance icon (iOS 18 and later). |
| `pantry-plan-app-icon.svg`, `pantry-plan-app-icon-dark.svg` | Editable sources for the two PNGs. |
| `pantry-plan-logo.svg` | Mark and name, for light backgrounds. |
| `pantry-plan-logo-on-dark.svg` | Mark and name, for ink or other dark backgrounds. |
| `pantry-plan-logo-one-color.svg` | Ink only, with the plate's centre left open. For print, stamps and single-color use. |
| `pantry-plan-mark.svg` | The mark on its own. |

Where the icon is used (if it changes, update all three):

- iPhone app: `ios/PantryPlan/Assets.xcassets/AppIcon.appiconset/AppIcon.png` (light) and `AppIcon-Dark.png` (dark appearance) are copies of the two PNGs.
- Watch app: `ios/PantryPlanWatch/Assets.xcassets/AppIcon.appiconset/AppIcon.png` is a copy of the light PNG. watchOS crops it to a circle; the mark fits inside.
- Website: `node scripts/make-icons.js` writes `icons/`. It draws the PNGs from the same geometry and turns `pantry-plan-app-icon.svg` into the rounded favicon. Bump `VERSION` in `sw.js` afterwards so installed copies pick up the new files.

Colors: ink `#1B1A17`, cream `#FFFDF8`, saffron `#FFE596`.

## Keeping it recognizable

- The mark is drawn on a 100-unit grid. The fork's shoulders follow a circle 3.5 units outside the plate, so the gap between fork and plate stays even. Keep that gap and the three tines; they are what make it a fork and a P rather than a generic plate icon.
- The plate rim (11.5 units) is slightly heavier than the handle (11) so the curve looks as heavy as the straight stem.
- Leave clear space around the logo at least as wide as the plate's radius.
- Smallest sizes: the mark 16 px tall, the logo 120 px wide.
- Don't stretch it, recolor it outside the palette, add effects, or draw rounded corners on the app icon.

The wordmark is custom lettering made of rounded strokes, not a font, so nothing needs installing. In the SVGs each letter is its own stroked path (width 12, round ends). If a print or cutting service asks for outlines, convert the strokes to outlines in a vector editor.
