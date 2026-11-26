---
name: Pantry Plan
description: Ink and Saffron. Plan five dinners, shop the packages in an aisle, cook at a glance on iPhone.
colors:
  canvas: "#FFFDF8"
  canvas-dark: "#121110"
  surface: "#F4F1EA"
  surface-dark: "#1F1D1A"
  hairline: "#DEDAD0"
  hairline-dark: "#3A3732"
  input-edge: "#75706A"
  input-edge-dark: "#8C877F"
  ink: "#1B1A17"
  ink-dark: "#F5F2EC"
  ink-secondary: "#55514A"
  ink-secondary-dark: "#BEB8AD"
  action: "#1B1A17"
  action-dark: "#F5F2EC"
  action-fill: "#1B1A17"
  action-fill-dark: "#F5F2EC"
  on-action: "#FFFFFF"
  on-action-dark: "#121110"
  action-soft: "#E9E4D8"
  action-soft-dark: "#2C2925"
  highlight: "#FFE596"
  highlight-dark: "#2B2410"
  highlight-track: "#E8CB72"
  highlight-track-dark: "#4F4425"
  highlight-meter: "#1B1A17"
  highlight-meter-dark: "#FFC83D"
  progress: "#1B1A17"
  progress-dark: "#FFC83D"
  progress-track: "#E4E0D7"
  progress-track-dark: "#3A3732"
  toggle-on: "#1B1A17"
  toggle-on-dark: "#C99A1E"
  danger: "#C0261A"
  danger-dark: "#FF8A80"
  danger-tint: "#FCEAE7"
  danger-tint-dark: "#3A1814"
  caution: "#7A4A00"
  caution-dark: "#FFD36B"
  caution-tint: "#FFF3D6"
  caution-tint-dark: "#342810"
  good-tint: "#F4F1EA"
  good-tint-dark: "#26231F"
  cook-card: "#FFF3CC"
  cook-card-dark: "#1F1D1A"
  cook-ink: "#1B1A17"
  cook-ink-dark: "#F5F2EC"
  cook-secondary: "#5A4A1E"
  cook-secondary-dark: "#BEB8AD"
  cook-quiet: "#F2E3B4"
  cook-quiet-dark: "#34322E"
  dinner-fajitas: "#F9D77E"
  dinner-fajitas-dark: "#5A4614"
  dinner-bowls: "#F6BFA8"
  dinner-bowls-dark: "#5C3020"
  dinner-fried-rice: "#DCCDEA"
  dinner-fried-rice-dark: "#4B3155"
  dinner-quesadillas: "#F2D2B0"
  dinner-quesadillas-dark: "#54391F"
  dinner-penne: "#F2C3CC"
  dinner-penne-dark: "#572838"
  dinner-sausage-rice: "#E6DCCB"
  dinner-sausage-rice-dark: "#403629"
typography:
  numeral:
    fontFamily: "SF Pro Rounded"
    fontWeight: 900
  headline:
    fontFamily: "SF Pro Rounded"
    fontWeight: 900
  dinner:
    fontFamily: "SF Pro Rounded"
    fontWeight: 700
  step:
    fontFamily: "SF Pro Rounded"
    fontWeight: 600
  row:
    fontFamily: "SF Pro"
    fontWeight: 600
  body:
    fontFamily: "SF Pro"
    fontWeight: 400
  kicker:
    fontFamily: "SF Pro"
    fontWeight: 700
rounded:
  ingredient: "16px"
  box: "18px"
  option: "20px"
  tile: "22px"
  block: "26px"
  panel: "28px"
  pill: "999px"
spacing:
  step-4: "4px"
  step-6: "6px"
  step-8: "8px"
  step-10: "10px"
  step-12: "12px"
  step-14: "14px"
  gutter: "18px"
  step-20: "20px"
  step-26: "26px"
  step-28: "28px"
components:
  mode-bar:
    backgroundColor: "{colors.surface}"
    rounded: "{rounded.pill}"
    padding: "6px"
  button-primary:
    backgroundColor: "{colors.action-fill}"
    textColor: "{colors.on-action}"
    rounded: "{rounded.pill}"
    padding: "0 16px"
  chip:
    backgroundColor: "{colors.canvas}"
    textColor: "{colors.action}"
    rounded: "{rounded.pill}"
    padding: "0 14px"
  dinner-tile:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    typography: "{typography.dinner}"
    rounded: "{rounded.tile}"
    padding: "14px"
  cost-block:
    backgroundColor: "{colors.highlight}"
    textColor: "{colors.ink}"
    typography: "{typography.numeral}"
    rounded: "{rounded.block}"
    padding: "18px"
  cost-box:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.box}"
    padding: "14px"
  shop-row:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    typography: "{typography.row}"
    padding: "10px 14px"
  undo-bar:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.canvas}"
    rounded: "{rounded.pill}"
    padding: "6px 16px"
  step-panel:
    backgroundColor: "{colors.cook-card}"
    textColor: "{colors.cook-ink}"
    typography: "{typography.step}"
    rounded: "{rounded.panel}"
    padding: "18px"
  gather-tile:
    textColor: "{colors.ink}"
    rounded: "{rounded.ingredient}"
    padding: "12px"
  caution-note:
    backgroundColor: "{colors.caution-tint}"
    textColor: "{colors.caution}"
    rounded: "{rounded.box}"
    padding: "12px 14px"
---

# Design System: Pantry Plan

## Overview

**Creative North Star: "Three places in a kitchen week"**

The app gets used in three places: on the couch deciding dinners, in a store aisle with one hand on a cart, and at the counter with messy hands. Each has its own mode, switched from a floating bar at the bottom: **Plan**, **Shop** and **Cook**. The same week drives all three. The look is warm paper with ink actions, a saffron highlight, heavy rounded numerals, and a color block that follows each dinner everywhere it appears.

The saved-week planner (saved plans, pantry, recorded prices, backups, AI meal review) opens full screen from the Library. It keeps its older layouts and takes the Ink and Saffron colors from the shared theme.

An earlier version of this system is published as an artifact, **Paper and Persimmon**; it predates the November 19 palette change and still shows persimmon.

**Key Characteristics:**

- Rounded black numerals carry the hierarchy: the sample total, shopping progress, dinner numbers and headlines.
- Ink for everything tappable and for selected states; one filled button per region. Saffron highlights, never signals.
- A color block per dinner (corn, tomato, plum, toasted tortilla, radish, rice), never used for anything else.
- Two saffron cards: the cost card on Plan and the cooking step card (pale saffron in light mode, a plain dark card in dark mode).
- Sample and actual costs never share a number or a box.
- Plain words and labeled icons, so the app works for any age: "Who's eating", "Saved weeks", "Estimated cost", "Your Walmart total".

## Colors

The frontmatter records the pairs in `ios/PantryPlan/Views/Theme.swift` and `ios/PantryPlan/Views/KitchenStyle.swift`. Unsuffixed names are light appearance; `-dark` names are dark appearance. Tokens without a dark value are the same in both.

Canvas is the ground for every screen and sheet; surface holds grouped things (dinner tiles, aisle groups, cost boxes, the mode bar track). Ink is the one heading and name color; secondary ink carries ingredients, package sizes and notes.

**Ink is the action color.** Buttons, chips, links, checkmarks and the selected mode are ink, so lightness carries them and they can never be mistaken for the error red under any color-vision difference. Filled actions invert in dark mode (near-white fill, dark label). Measured: the primary label is 17.4:1 light and 16.9:1 dark; secondary text is 7.0:1 on cards; the checkbox edge is 4.3:1; meters are at least 6:1 against their tracks. Every pair passes with Increase Contrast.

**Saffron highlights; it never signals.** The cost card is saffron with ink text, its meter is ink (saffron in dark mode), and shopping progress is ink (saffron in dark mode). Nothing depends on telling saffron apart from another color: blue-yellow discrimination falls with age.

Red is reserved for errors and amber-brown for things the shopper must act on: the Walmart app did not open, groceries left in the cart, items to add by hand. Switches use ink in light mode and a deep saffron in dark mode so the white knob stays visible. There is no green: good news reads in plain ink.

**Increase Contrast.** When the iPhone's Increase Contrast setting is on, ink and actions turn pure black (white in dark), secondary ink darkens or brightens, and hairlines and field edges strengthen. Progress tracks are their own token, not the hairline, so meters keep 3:1 when hairlines darken. Values live beside the normal ones in `Theme.swift` (`contrastLight`, `contrastDark`).

**Never color alone.** Every warning and error carries a warning triangle and words (`WarningText`), and the budget line carries a check or a warning icon as well as "under" or "over".

The cooking step card is pale saffron with ink text in light mode (dark text on a light ground reads best in a lit kitchen) and a plain dark card in dark mode; Next is the ink action, Back a quiet tint. The undo bar is an ink capsule with canvas text. The dinner tones always carry ink text and deepen in dark mode.

The palette study behind these choices (four palettes on identical screens, contrast and color-vision checks, sources) is in `captures/palette-ink-saffron/` with the shipped captures.

## Typography

**The Numeral Rule.** Numbers that answer the screen's question are the biggest thing on it: the sample total on Plan, packages in the cart on Shop, the dinner number on each tile. Set them in SF Pro Rounded at black weight with tabular digits.

Mode headlines ("5 dinners for 2") and the recipe name in Cook use the rounded black large title. Dinner names use rounded bold title 3. Cooking steps use rounded semibold title 2 on the cook card. Shop row names use SF Pro semibold title 3, larger than a usual list, so they read at arm's length. Supporting text is subheadline and footnote. Section labels are bold subheadline in sentence case: uppercase, stretched labels were the hardest text to read and were removed.

Every size follows Dynamic Type. The Plan total caps at 76 points and the Shop count at 88.

## Layout

Every screen has an 18-point side gutter. Plan stacks its sections 18 points apart, Shop and Cook 20, Household 26. Content scrolls under the floating mode bar, with 28 points of bottom padding.

- **Plan:** a tappable headline sentence ("5 dinners ⌄ for 2 people ⌄"); "Household" and "Help and more" chips; the "Your week in 3 steps" card (or the week wrap / skip card); dinner rows with a dish picture, "Dinner N", name, uses and a labeled Swap button; a compact cost card; **Shop for N items**; "Choose dinners yourself", "Find a dinner with AI", "Pick 5 different dinners" and "Share this week" as stacked chips. No intro cards at launch. Choose dinners is a searchable, filtered, headed list with a live cost bar and one "Use these N dinners" button.
- **Shop:** a two-way choice, "In the store" or "Order on Walmart". In the store: count and meter, the estimate, aisle groups in walking order (produce, meat, dairy and eggs, tortillas and bread, pantry shelves, frozen), "In your cart", Share list. On Walmart: Estimated and Your Walmart total boxes, the Walmart button, "What gets added", pickup and prices. Both end with "Next: start cooking".
- **Cook:** a strip of this week's dinners; the recipe name; the step card; gather tiles in two columns; All steps.

At accessibility text sizes, side-by-side rows stack, the mode bar shows names without icons, the dinner tile's number column becomes a band across the top, the cooking buttons stack, and Shop's two cost boxes collapse to one line so the aisle list stays near the top. The dinners stay right under the cost card at every size.

## Elevation & Depth

There are no shadows. Separation comes from surface against canvas, hairlines, and the two saffron cards. Sheets, menus and confirmation dialogs use iOS presentation.

## Shapes

Buttons, chips, the mode bar and its segments, the undo bar and meters are pills. Grouped content uses large continuous corners: 16 points for gather tiles, 18 for cost boxes and fields, 20 for swap options, 22 for dinner tiles and aisle groups, 26 for the cost block and 28 for the cooking panel. Never put a colored stripe on one side of a card; the dinner tile's number column is a full block, not an accent edge.

## Components

| Screen | Interaction and rationale | Alternative and tradeoff |
| --- | --- | --- |
| Mode bar | Plan, Shop and Cook as three 50-point pill segments at the bottom of every screen. The current mode fills with ink. | A system tab bar would look like every other app and gives smaller targets; the custom bar costs some native behavior, such as tab-bar minimization. |
| Plan | Ordered by the three questions people bring (Nov 19 information-design pass, research/INFORMATION-DESIGN-2026-11-19.md): what are we eating, does it fit, what next. A compact cost card (48-pt figure, budget in words, bar) precedes the dinners; tiles show the name, what it uses and a chevron, plus "Cooked" when true. Tapping a dinner opens its cooking steps; Swap is the tile's only button. **Shop for N items** is the one filled button; "Pick 5 different dinners" (rotates away from the dinners on screen) and Share are chips. New dinners and Swap raise an undo bar. | Favorites and the Cook chip moved off the tiles (favorites live in Swap and after cooking), which removes ten buttons from the screen at the cost of one extra step to favorite a dinner. |
| Swap a dinner | A sheet names the dinner being replaced, lets it be favorited, and lists alternatives in short headed groups: Your favorites, Uses up your leftovers, then Chicken, Beef, Turkey, Smoked sausage, Beans, Eggs. Each row shows its color, what it uses and the sample price change. One tap swaps. | With 25 dinners there are about 20 alternatives; headings keep that scannable instead of one long list. |
| Who's eating | One page, opened from the "Who's eating" chip: people and dinners with large plus and minus discs, budget, shopping-day chips, taste chips, a typed request matched by Claude Haiku, food at home and dinners to skip. Plan next week is here too. Save re-plans the week. | One long page replaces two linked screens; it scrolls further but never hides a setting behind another screen. |
| Shop | "In the store" shows a large count, 68-point rows grouped by aisle and "Tap an item when it's in your cart"; checked rows drop to "In your cart" with a light haptic. "Order on Walmart" shows the two totals, the Walmart button and what gets added. The choice is remembered. | One screen for both paths showed everything to everyone; the split costs one tap for someone who does both. |
| Walmart send | Opens only the Walmart app with the week's packages added to the existing cart. After a send, the button reads "Send to Walmart again…" and asks first, offering "Send only what's new" when the list grew and warning about leftovers from changed dinners. If the app does not open, nothing is added and a browser option appears. | A browser link would always work but lands signed-out shoppers in a guest cart. |
| First-run guide | Three full-screen cards (Plan, Shop, Cook), one sentence each, with Skip, Next and a "1 of 3" bar. Shown once; reopened from Saved weeks and help. | Built-in step-by-step help matters most for older users; anyone who knows the app skips it in one tap. |
| Cook | A dinner strip, the recipe name, one step at a time on the step card with 60-point Back and Next, then tap-to-gather ingredient tiles. The last step offers "Done · mark cooked", which marks the tile on Plan. The screen stays awake. | Showing every step at once suits reading ahead; All steps provides that without making the counter view small. |
| Saved weeks and help | Saved weeks and the full planner, food-suggestion pairing, and "How Pantry Plan works". | Keeping the older planner reachable preserves saved work, at the cost of a second visual vocabulary inside it. |

Primary buttons are 56-point ink pills with white labels (near-white with dark labels in dark mode); a disabled one turns surface with secondary ink. Chips are 44-point outlined pills with ink labels; a selected chip fills with ink. Nothing is smaller than 44 points. Pressed controls dim and scale slightly.

**Icons.** Every icon has a visible word beside it, except the mode bar at accessibility sizes, which shows words only. Swap uses left-right arrows (circular arrows read as "refresh"), Pick new dinners uses shuffle, Saved weeks a clock, Who's eating two people, Shop a cart. Dinner tiles and aisles have no icons: the symbols they had suggested meanings they did not carry.

**Review scope.** The SwiftUI views and theme are the implementation reference. `captures/palette-ink-saffron/` holds the Ink and Saffron captures (light with all sheets, dark, and Increase Contrast light and dark); the v3 and v2 captures below show the earlier persimmon colors. `captures/redesign-v3/` holds the all-ages update (light, dark, accessibility-extra-large text and Increase Contrast, plus the guide, both Shop paths and the flows). `captures/redesign-v2/` holds iPhone 17e simulator captures at 1170 × 2532: the main screens in light, dark and accessibility-extra-large text; the Household, Swap, Library and Pickup and prices sheets; flow results (Generate with undo, undo restored, Swap, a send with no Walmart app present, the resend choice, a dinner marked cooked, the saved-week planner); and `compare.png`, the old and new home, shopping and recipe screens at the same size, readable and blurred. The flows ran through debug-only launch options that call the same actions as the buttons, not through touches. Physical-device touch, VoiceOver order, live AI matching and real retailer cart contents remain outside this review.

## Do's and Don'ts

### Do:

- Do keep Shop for N items as Plan's one filled button, with the dinners above it at every text size.
- Do put a visible word beside every icon, and use the words people already say.
- Do give every warning a triangle icon and words, never color alone.
- Do label every invented price "Sample" or "at sample prices" and keep the Actual total to what the shopper entered.
- Do use a dinner's color block for that dinner only, and always with ink text.
- Do keep shop rows at least 68 points tall and cooking buttons 60.
- Do ask before a second Walmart send in the same week.

### Don't:

- Don't present a Walmart handoff as an order or a verified live price.
- Don't add green, shadows or a colored edge stripe on cards.
- Don't put more than one filled ink button in a region.
- Don't give saffron a meaning, or use the dinner colors or red for actions.
- Don't let a kicker grow into a headline at large text sizes.

## November 25 sprint update

Plan keeps its adaptable household sentence, with **Find a dinner** and **Add your own** directly below. A compact example-price estimate and a single next action replace the repeated step dashboard. Find and Swap use the same search surface and a short catalog-based set of results. Recommendations show a time estimate and a change to the week’s whole basket. A full-week review shows every suggested dinner and the resulting estimate before applying.

The new-dinner editor shows the groceries and amounts already entered. **Add a grocery** opens the grocery search. An optional recipe reference photo lives in device storage and can be opened in a zoomable reader in Cook. The existing finished-dish photo is a separate attachment.

Shop surfaces the grocery aisles directly after the checklist summary. Food already at home, possible leftovers and shared package counts are available under **How the list was calculated**. After-shopping options show which change keeps other dinners covered, which option changes two dinners and what packages a household would need to buy. The original shopping list remains available after a swap.
