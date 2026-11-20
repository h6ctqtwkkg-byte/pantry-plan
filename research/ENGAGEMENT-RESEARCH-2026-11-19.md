# What keeps people coming back, and what it means for Pantry Plan

November 19, 2026. Research only; no app changes. The sources are at the end, with notes on how strong each one is.

## The one finding that frames everything

**Pantry Plan is a weekly product, not a daily one.** Brian Balfour (Reforge) argues that you measure retention at the problem's natural frequency, and that teams get into trouble when they try to make a product more frequent than its problem. People shop and plan dinners once a week. So "engaged" means **the household comes back every week and the week works**, not opening the app every day. Daily streaks, daily pushes and points would be pushing against the product's real rhythm.

What matters most is that the menu is good and getting it costs almost no effort. Meal kits show the failure case. One independent study, quoted in an investor report, put HelloFresh's typical customer tenure at about five months. Shoppers who joined on a discount and felt locked in tended to cancel. HelloFresh's answer was flexibility: pausing and skipping instead of cancelling. No habit loop rescues a menu people don't want, which is exactly what the Saturday text test (Nov 28 and Dec 5) is designed to measure.

## The design canon, and what each thinker means for this app

| Who / book | Core idea | For Pantry Plan |
|---|---|---|
| Don Norman, *The Design of Everyday Things* | Signifiers, feedback, mapping; design for error | Already strong: undo, visible cart count. Keep every action reversible. |
| Dieter Rams, ten principles | Honest; "as little design as possible" | Matches the price-honesty rules. Don't decorate. |
| Steve Krug, *Don't Make Me Think* | Self-evident screens; cut half the words, then half again | The pilot felt like "way too much". Show the first menu before asking any questions. |
| Jakob Nielsen, 10 heuristics | Visibility of status; recognition over recall | Show last week and favorites; don't make people remember what they liked. |
| Alan Cooper, *About Face* | Goal-directed design; most users stay "perpetual intermediates" | Design for a person on their 10th week, not only the first run or experts. |
| Clayton Christensen / Bob Moesta, Jobs to Be Done | People "hire" a product to make progress | The job: *dinner is sorted for the week and fits the budget, without me thinking hard.* |
| Kathy Sierra, *Badass: Making Users Awesome* | People stay with products that make them better at something; avoid "cognitive leaks" | Make the household feel good at weeknight dinners. Remove nagging doubts like "did that go in the cart?" |
| BJ Fogg, *Tiny Habits* (B = Motivation × Ability × Prompt) | Make the behavior tiny and attach it to a prompt | Planning should be one tap ("Looks good") prompted at the time they shop. |
| Nir Eyal, *Hooked* (and his later *Indistractable*) | Trigger → action → variable reward → investment | Use the *trigger* and *investment* parts honestly. Skip variable rewards: nothing in a grocery list should feel like a slot machine. |
| Daniel Kahneman, *Thinking, Fast and Slow* | Peak-end rule; defaults; loss aversion | Give the week a good ending; make good choices the default. Don't use loss aversion against the shopper. |
| Thaler & Sunstein, *Nudge* | Choice architecture; defaults are powerful | Default next week to "the same, with a couple of new dinners". |
| James Clear, *Atomic Habits* | Obvious, attractive, easy, satisfying | Overlaps with Fogg; "satisfying" points to a clear finish. |
| Mark Weiser / Amber Case, *Calm Technology* | Use the smallest possible amount of attention; inform and calm | The ideal is one quiet weekly moment, then out of the way. |
| Edward Tufte | Data-ink; show the numbers that matter | The cost card is one number and one bar. Keep it that way. |
| Harry Brignull, *Deceptive Patterns* | Name and avoid manipulative UI | No confirmshaming, fake urgency, roach-motel cancel or guilt notifications. |
| Self-determination theory (Ryan, Rigby, Przybylski) | Lasting motivation comes from autonomy, competence and relatedness | The household chooses (autonomy), cooks successfully (competence), and plans together (relatedness). |

## Retention science, with how solid it is

- **Habits form through repetition in a stable context** (Lally et al., 2010). The median was about 66 days, but individuals ranged from 18 to a projected 254 days. *Missing one occasion didn't hurt.* Implication: anchor planning to the same weekly moment, and forgive skipped weeks. Solid study, small sample (82 people), self-reported.
- **Broken streaks drive people away** (Silverman & Barasch, *JCR* 2023). Intact streaks increase engagement, broken ones push people off the behavior, and the effect is worse when people blame themselves. The authors advise against "you broke your streak" messages. Implication: **no consecutive-week streaks.** Thanksgiving week alone would break them.
- **Duolingo's streak results** (company blog): streaks help a daily learning app, and the gains came from making streaks *more forgiving*, for example the weekend amulet. That's evidence for forgiveness, not for adding streaks to a weekly product.
- **The fresh start effect** (Dai, Milkman & Riis, 2014): new goals spike after landmarks such as a Monday, the start of a month, New Year or the school year. Implication: the right moments to invite people back are a new week, January and back to school. Solid field data.
- **Endowed progress and goal gradient** (Nunes & Drèze, 2006): people finish faster when they start with some progress. Implication: once shopping is done, the week should already feel partway there. Classic study; I checked secondary summaries, not the exact figures.
- **The IKEA effect** (Norton, Mochon & Ariely, 2012): people value what they helped make, *but only when it succeeds*. Implication: favorites, skipped dinners and pantry staples are the household's own work. Make that visible, and never throw it away.
- **Implementation intentions** ("when X, I will Y") (Gollwitzer & Sheeran): the 2006 effect was d = 0.65, but a later bias-corrected meta-analysis put it at roughly 0.15 to 0.35. Implication: asking "when do you shop?" helps, though modestly.
- **Choice overload** (Chernev et al., 2015): it is real when the task is hard, the person's preferences are unsure and their goal is to minimize effort. That describes deciding dinner on a weeknight exactly. Implication: offer one ready menu with one alternative per dinner, not a catalog.
- **Peak-end rule** (Kahneman, Redelmeier): people remember the peak and the ending of an experience. A 2022 meta-analysis supports it but found that the average of the whole experience predicts nearly as well. Implication: a good ending is worth building, but it can't make up for a bad week.
- **Notifications:** in a retail-app experiment, more non-personalized pushes led to more uninstalls (Wohllebe et al., 2021). Heavy notification load is linked to stress (Pielot et al., 2014). Implication: at most one relevant notification a week, at a time the shopper chose.
- **Meal-planning app abandonment:** the published figures (for example "25% retained at 30 days") come from vendor blogs and I couldn't verify them. The reasons they give are consistent: rigid plans with no easy swap, poor fit, and overwhelm. Treat this as weak evidence that points the same way as the stronger work above.

## What we can do to the app

Ordered by evidence and fit. Items 1 to 4 are small and fit the current code: favorites, cooked marks and the week carry-forward already exist.

1. **Next week is ready before they ask.** When a week ends, build next week from favorites and last week ("the same, with two new dinners"), each with one ready alternative. The first screen says *"Your week is ready · 5 dinners · about $62"* with **Looks good** and **Change one**. This applies Fogg's ability, the power of defaults, choice overload and the Saturday text test idea, inside the app.
2. **One weekly prompt at the shopper's chosen time.** Ask once, "When do you usually shop?", and send one local notification then: "Next week's dinners are ready." Never a follow-up, never guilt, and it can be turned off in one tap. This applies Fogg's prompt, implementation intentions, Lally's stable context and the notification research. *Needs the iPhone notification permission prompt.*
3. **Give the week a good ending.** After the last dinner is marked cooked, or on shopping day, show a quiet summary: "4 of 5 dinners cooked · 2 new favorites", then **Plan next week**. It must be truthful: no savings claims, and the cost stays an estimate. This applies the peak-end rule and Sierra's competence.
4. **Progress without streaks.** Show "Dinners this week: 2 of 5 cooked" in Cook mode, counting from when shopping is done. If anything is counted over time, use a total that never resets ("12 weeks planned"), never a consecutive streak. A skipped week is called "Skipped", with no penalty. This applies the goal gradient and Silverman & Barasch.
5. **Make the household's own work visible.** Show "Planned around your 6 favorites" and "Skipping 2 dinners you don't want", and let people favorite a dinner straight from the cooked step, which already exists. This applies the IKEA effect, SDT autonomy and Hooked's investment step, used honestly.
6. **Skip a week instead of quitting.** Add a clear "Skip this week" so travel or a holiday week isn't a failure, and next week is still ready. This applies the HelloFresh flexibility lesson and streak forgiveness.
7. **Share the week with the household.** Add a share button that sends the menu and list as text to a partner. This applies SDT relatedness, and couples and families plan together. It's small with iOS's built-in share sheet; a live shared list would be a much bigger project.
8. **Fresh start moments, lightly.** On the first week of January or the school year, offer "Try a few new dinners this week?" once. This applies the fresh start effect.
9. **Close cognitive leaks.** Make sure every "did that work?" moment has an answer: "All 21 items are on your list", "Sent to Walmart: check the cart there". This applies Sierra's cognitive leaks and Nielsen's visibility of status.

## What not to do

- Daily notifications, "we miss you" messages, or anything sent after the shopper ignores the weekly prompt.
- Streaks, badges, points, confetti for groceries, or random rewards.
- Guilt copy ("Are you sure you want to give up on healthy dinners?"), fake urgency on prices, or cancelling that is harder than starting.
- Savings claims or "you saved $X". The product invariants rule these out, and they would be dishonest while prices are examples.
- Adding questions before the first menu. The pilot already showed that this loses people.

## Suggested order

Run the Saturday text test first. It tells us whether the *menu* is good, and every idea above depends on that. Items 1, 3 and 4 can be built now without conflicting with it. Item 2 (the notification) is best built after the test shows people reply to a weekly prompt.

## Sources

- Silverman & Barasch, "On or Off Track: How (Broken) Streaks Affect Consumer Decisions," *JCR* 2023 — [CU Boulder summary](https://www.colorado.edu/business/faculty-research/2023/04/19/or-track-how-broken-streaks-affect-consumer-decisions), [Psychology Today](https://www.psychologytoday.com/us/blog/ulterior-motives/202306/how-broken-streaks-sap-motivation)
- Lally et al. 2010, habit formation — [BPS Research Digest](https://bps.org.uk/research-digest/how-form-habit), [critique of the 66-day figure](https://www.thebehavioralscientist.com/articles/how-long-to-form-a-habit)
- Dai, Milkman & Riis 2014, fresh start effect — [paper PDF](https://faculty.wharton.upenn.edu/wp-content/uploads/2014/06/Dai_Fresh_Start_2014_Mgmt_Sci.pdf)
- Duolingo streak experiments — [Duolingo blog](https://blog.duolingo.com/improving-the-streak), [making.duolingo.com](https://making.duolingo.com/how-streaks-keep-duolingo-learners-committed-to-their-language-goals), [Lenny's Newsletter](https://www.lennysnewsletter.com/p/behind-the-product-duolingo-streaks)
- Nunes & Drèze 2006, endowed progress — [secondary summary](https://www.renascence.io/behavioral-biases/endowed-progress-effect)
- Norton, Mochon & Ariely 2012, IKEA effect — [Harvard DASH full text](https://dash.harvard.edu/handle/1/12136084)
- Gollwitzer & Sheeran, implementation intentions — [The Behavioral Scientist](https://www.thebehavioralscientist.com/glossary/implementation-intentions)
- Chernev, Böckenholt & Goodman 2015, choice overload — [Kellogg](https://www.kellogg.northwestern.edu/faculty/research/detail/2015/when-product-assortment-leads-to-choice-overload-a-conceptual)
- Kathy Sierra, *Badass* — [O'Reilly](https://oreilly.com/library/view/badass-making-users/9781491919057), [Business of Software talk](https://businessofsoftware.org/2013/03/kathy-sierra-on-designing-for-badass)
- BJ Fogg, Behavior Model — [bjfogg.com](https://bjfogg.com/)
- Self-determination theory and technology — [selfdeterminationtheory.org](https://selfdeterminationtheory.org/topics/application-technology/), [Peters, Calvo & Ryan 2018](https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2018.00797/pdf)
- Peak-end rule — [Wikipedia overview with meta-analysis caveats](https://en.wikipedia.org/wiki/Peak%E2%80%93end_rule)
- Natural frequency and retention — [Brian Balfour on Churn.fm](https://churnfm.buzzsprout.com/272333/episodes/16609089-e281-the-foundational-laws-of-retention-that-haven-t-changed-in-the-ai-era-with-brian-balfour), [a16z benchmarks](https://a16z.com/do-you-have-lightning-in-a-bottle-how-to-benchmark-your-social-app/)
- Notifications — [Wohllebe et al. 2021](https://businessperspectives.org/images/pdf/applications/publishing/templates/article/assets/15070/IM_2021_02_Wohllebe.pdf), [NN/g](https://www.nngroup.com/articles/push-notification/)
- Deceptive patterns — [overview](https://builtin.com/design-ux/dark-patterns-regulation)
- Meal kits and meal-plan apps (weak sources) — [HelloFresh short report](https://goldenlake.substack.com/p/short-report-hellofresh-etr-hf), [Fast Company](https://www.fastcompany.com/3064792/meal-kit-customers-dine-and-dash), [Member Kitchens](https://memberkitchens.com/updates/why-meal-plan-members-cancel)
- Dinner decision stress — [Talker Research](https://talkerresearch.com/seafood-ranks-among-americans-most-satisfying-end-of-week-meals/), [HelloFresh survey](https://www.hellofresh.com/eat/reports/back-to-school-and-grocery-shopping-stress)
