# Showing the information the easiest way

November 19, 2026. The owner asked for more designer thinking and research on how to show Pantry Plan's information as simply as possible, alongside a wider range of dinners. This note gives the principles, how strong each one is, and what changed in the app.

## What the research says

1. **People scan headings and numbers, then read only what they need.** Eyetracking shows the "layer-cake" pattern: eyes jump between headings and skip the text under them (NN/g). Digits stand out from words in peripheral vision, so numbers should be written as numerals (NN/g). *Strong, for general readers.* The caveat is that lower-literacy readers scan less, and for older readers numbers work best with words beside them (CDC numeracy guidance). So write "$2.07 over your $40.00 budget", not just "−$2.07".
2. **People hold only about four things in mind at once** (Cowan 2001, revising Miller's "seven"). *Solid but debated: some studies find closer to two.* A screen should answer a few questions in a few chunks, not show everything at once.
3. **Show the main thing first and put the rest one step away.** Progressive disclosure improves learnability, efficiency and error rates, provided the split between first and secondary is right (Nielsen/NN/g). *Strong design guidance.* Anything on the first screen signals that it matters.
4. **Glanceable surfaces have seconds, not minutes.** The widely quoted figures (about 30 seconds on a phone screen, 3 on a watch) come from an industry rule of thumb. Lab studies of glanceable visuals support one big number or one simple bar over detail. *Moderate.*
5. **While cooking, people want each step's ingredients with the step.** A guided mode that keeps your place and shows per-step ingredients was the most wanted feature in a cooking survey (Allspice, n=354, self-reported). Recipe app usability testing (Epicurious) and reviews (Samsung Food) point to switching between ingredients and steps as a real friction. *Moderate: survey and case studies, not controlled trials.*
6. **Too many options at once stalls a decision** when the task is hard and preferences are unclear, which describes a weeknight dinner swap (Chernev et al. 2015 meta-analysis). *Solid with moderators.* With 25 dinners, the choice needs structure, not a longer flat list.
7. **A week that repeats itself is the top complaint about meal planners** (rigid plans and boredom; vendor sources, weak). That matches the owner's "we have all of the same exact meals".

## What changed

| Screen | Before | Now | Principle |
|---|---|---|---|
| Plan | A big "Pick 5 new dinners" button first, a 76-pt cost card, then dinners; the next step was an outlined box at the bottom | The questions in order: what are we eating (the dinners come right after a compact cost card), does it fit (the cost in words and a bar), what next (**Shop for 21 items** is the one filled button). Picking different dinners and Share sit below as smaller buttons. Dinner tiles are shorter: name, what it uses, a chevron, and "Cooked" only when it's true. | 1, 2, 3 |
| Swap | One flat list, which would be about 20 rows now | Short headed groups: **Your favorites**, **Uses up your leftovers**, then **Chicken, Beef, Turkey, Smoked sausage, Beans, Eggs**. Each row still shows the price change in words and digits. | 1, 6 |
| Shop | Leftovers as one long sentence | **Left over, won't keep long** with one item per line | 1, 2 |
| Cook | Ingredients only in a grid below the step card | Under each step: **Uses: 340 g frozen chicken breasts · 2 bell peppers · 1 yellow onion** | 5 |
| The menu itself | 6 dinners; the same menu every week; "Pick 5 new dinners" could return the same five | **25 dinners** from 26 everyday groceries. Next week rotates away from this week's dinners, unless they're favorites. "Pick 5 different dinners" avoids the ones on screen. A week has at most two of one main ingredient and two of one style. | 6, 7 |

## The 25 dinners

Groceries added, each matched to a Walmart item (ID, size): ground beef 1 lb roll (15136791), russet potatoes 5 lb (10447837), Great Value spaghetti 16 oz (10534115), Great Value diced tomatoes 14.5 oz (10450990), Great Value frozen broccoli 12 oz (735585383). Example prices remain invented.

- **Chicken:** sheet-pan fajitas, burrito bowls, chicken and cheese quesadillas, Cajun chicken and rice, chicken and broccoli stir-fry, chicken marinara penne, sheet-pan chicken with potatoes and peppers, chicken fried rice
- **Beef:** spaghetti with meat sauce, beef tacos, cheesy beef and potato skillet, beef and broccoli rice bowls
- **Turkey:** turkey marinara penne, ground turkey tacos, turkey and bean chili, turkey spaghetti with tomatoes
- **Smoked sausage:** red beans and rice, sausage with peppers and potatoes, sausage and tomato penne
- **Beans and eggs:** black bean and corn quesadillas, black bean and corn rice bowls, egg fried rice, egg and black bean breakfast tacos, loaded baked potatoes, potato, pepper and egg hash

They're unvalidated samples like the first six, with plain steps and safe temperatures (poultry and ground turkey 165°F, ground beef 160°F; smoked sausage is precooked). No nutrition, allergen or time claims.

## How planning stays fast

The planner used to price every combination in full. With 25 dinners plus up to 8 of the household's own, that would be millions of menus. It now scores each combination with the basket's own arithmetic (pantry subtracted once, shared cans and onions added before rounding, whole packages) and prices only the winner in full. A test checks the quick score against the full basket on 240 random menus. Above 60,000 combinations it searches a pool of the most suitable dinners, so "cheapest" means cheapest among the dinners searched.

## Sources

- [NN/g: F-shaped pattern and other scanning patterns](https://www.nngroup.com/articles/F-shaped-pattern-reading-web-content/)
- [NN/g: Show numbers as numerals](https://www.nngroup.com/articles/web-writing-show-numbers-as-numerals/)
- [CDC: numeracy](https://www.cdc.gov/healthliteracy/researchevaluate/numeracy.html)
- [Cowan 2001, The magical number 4](https://pubmed.ncbi.nlm.nih.gov/11515286/)
- [NN/g: Progressive disclosure](https://nngroup.com/articles/progressive-disclosure/)
- [digital.gov: glanceable moments](https://digital.gov/2015/06/02/trends-on-tuesday-thinking-about-your-agencys-glanceable-moment-strategy), [Cajamarca et al. 2023, glanceable visualizations with older adults](https://orca.cardiff.ac.uk/160960/1/3563657.3596109.pdf)
- [Allspice cooking survey](https://allspicelabs.com/data/study), [Epicurious usability case study](https://usableinterface.com/case-studies/epicurious/), [Samsung Food UX review](https://ssims.co.uk/personal/blog/picking-apart-Samsung-Food-a-UX-Design-exercise)
- [Chernev, Böckenholt and Goodman 2015](https://www.kellogg.northwestern.edu/faculty/research/detail/2015/when-product-assortment-leads-to-choice-overload-a-conceptual)
- Walmart items: [ground beef](https://www.walmart.com/ip/80-Lean-20-Fat-Ground-Beef-Chuck-1-lb-Roll-Fresh-All-Natural/15136791), [potatoes](https://www.walmart.com/ip/Fresh-Whole-Russet-Potatoes-5lb-bag/10447837), [spaghetti](https://www.walmart.com/ip/Great-Value-Spaghetti-16oz/10534115), [diced tomatoes](https://www.walmart.com/ip/Great-Value-Diced-Tomatoes-in-Tomato-Juice-14-5-oz-Can/10450990), [broccoli](https://www.walmart.com/ip/Great-Value-Frozen-Broccoli-Florets-12-oz-Steamable-Bag/735585383)

## Second pass, same day: "I don't know where to start"

The owner found the app hard to start with, setting up the household complicated, and the dinner list oddly laid out, and asked whether food pictures are needed.

| Finding | Source and strength | Change |
|---|---|---|
| Swipe-through tutorials don't improve task success and people rate the app *harder* after reading them; contextual help works better | NN/g mobile tutorials study, 70 participants ([article](https://www.nngroup.com/articles/mobile-tutorials/), [onboarding](https://www.nngroup.com/articles/mobile-app-onboarding/)). Strong for this question. | No intro cards at launch. A **"Your week in 3 steps: 1 Plan · 2 Shop · 3 Cook"** card on Plan shows what's done, what's now, one sentence of what to do, and one button. Shop and Cook say "Step 2 of 3" and "Step 3 of 3". The steps use the mode bar's names. |
| A step indicator should show the current position and what remains, and an informational one shouldn't look tappable | Design system guidance (Visa, SaaSFrame, Trimble). Moderate. | The step segments are information; the single button does the next step. VoiceOver reads "Step 2 of 3, Shop, current step". |
| Icons and buttons need words | NN/g; a UserTesting study of 190 icons (88% vs 60% correct with labels) ([NN/g](https://www.nngroup.com/videos/icon-text-labels/)). | "Saved weeks" became **Help and more**; "Who's eating" became **Household**; the old planner moved under **Advanced** as "Detailed planner". |
| A form written as a sentence ("5 dinners for 2 people") raised completion 25–40% in one A/B test | Wroblewski/Vast.com 2010 ([report](https://konigi.com/blog/mad-libs-style-form-increases-conversion-25-40)). One test, other variables. | The Plan headline is the setting: tap **5 dinners ⌄** or **2 people ⌄**. People rescale the same dinners; more dinners keep these and add new ones (undoable). |
| Steppers suit small nudges from a common default; showing every option suits a short range | NN/g input steppers ([article](https://nngroup.com/articles/input-steppers)), Apple HIG. Moderate. | The household sheet asks **"How many people are eating?"** and **"How many dinners this week?"** with every answer as a button (Just me, 2 … 8). Shopping day, reminders, typed requests, your own dinners, next week and Never suggest fold under **More options**. |
| Pictures are recognized faster and remembered better than words, more so for older adults; concrete pictures beat abstract icons | Picture superiority effect; Chen et al. 2020 *Applied Ergonomics*; Leung et al. 2011 ([overview](https://Www.Wikipedia.org/wiki/Picture_superiority_effect), [Leung](https://www.cs.ubc.ca/labs/edapt/papers/leung2011.pdf)). Solid for recognition. | Each dinner row leads with a **picture of the dish type** on the dinner's color (Apple emoji drawings such as 🌮 🍝 🥔 🥦), then "Dinner 1 · Next up", the name, what it uses, and a labeled Swap button. The same pictures appear in Swap. |
| Food photos raise appeal modestly; vivid photos help, and they can hurt for unfamiliar dishes | Ohio State color-saturation study ([OSU](https://news.osu.edu/how-color-in-photos-can-make-food-look-tastier/)); vendor "+30%" figures are unsourced. Moderate. | **Not added yet.** Licensed stock photos would show other people's versions of each dish, which the project rules forbid ("no invented recipe photography"). USDA MyPlate Kitchen photos are licensed for non-commercial use only ([MyPlate](https://myplate-prod.azureedge.us/resources/graphics/photography/red-beans-and-rice)). The honest route to real photos is to cook each of the 25 dinners once and photograph them; that's the owner's call. |
