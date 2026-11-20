"""Builds the simplified Pantry Plan flow as one SVG for pasting into Figma (four 390x844 phones)."""
import sys
from xml.sax.saxutils import escape

C = dict(canvas="#FAF8F2", surface="#EFEBE1", hair="#D9D4C8", ink="#1E2430", ink2="#53596A",
         action="#283D63", soft="#E5EAF3", on="#FFFFFF", caution="#8A5100", ctint="#FFF3D6",
         berry="#D81E4A", citrus="#F08A12", pear="#E3AE2F")
RND = "SF Pro Rounded"
TXT = "SF Pro"
W, H, GAP = 390, 844, 60
out = []


def t(x, y, s, size=17, weight=400, fill=C["ink"], family=TXT, anchor="start"):
    out.append(f'<text x="{x}" y="{y}" font-family="{family}" font-size="{size}" font-weight="{weight}" '
               f'fill="{fill}" text-anchor="{anchor}">{escape(s)}</text>')


def r(x, y, w, h, fill, rx=0, stroke=None):
    s = f' stroke="{stroke}" stroke-width="1"' if stroke else ""
    out.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}"{s}/>')


def button(x, y, w, label, primary=True, h=50):
    r(x, y, w, h, C["action"] if primary else C["soft"], 14)
    t(x + w / 2, y + h / 2 + 6, label, 17, 600, C["on"] if primary else C["action"], anchor="middle")


def phone(i, name):
    x0 = i * (W + GAP)
    out.append(f'<g id="{escape(name)}" transform="translate({x0},0)">')
    r(0, 0, W, H, C["canvas"], 44)
    t(28, 34, "9:41", 16, 600)
    return x0


def end():
    out.append("</g>")


def tabbar(active):
    r(0, 778, W, 66, C["canvas"]); r(0, 778, W, 1, C["hair"])
    for j, label in enumerate(["This week", "Groceries"]):
        cx = 98 + j * 194
        t(cx, 812, label, 12, 600, C["action"] if label == active else C["ink2"], anchor="middle")


# 1. This week: a ready menu, nothing asked first.
phone(0, "1 · This week")
t(20, 96, "This week", 34, 700, family=RND)
t(20, 122, "3 dinners for 2 · Sample total $31.50", 15, 400, C["ink2"])
t(20, 142, "Walmart sets the real price when you send the cart.", 13, 400, C["ink2"])
cards = [("Sheet-pan chicken fajitas", "Chicken, peppers, onion, tortillas", "Swap"),
         ("Chicken & black bean burrito bowls", "Shares the chicken, salsa and cheese", "Swap"),
         ("Egg fried rice", "Rice and oil from home", "Swap for quesadillas · saves $7.51")]
y = 164
for name, sub, swap in cards:
    r(16, y, 358, 112, C["surface"], 18)
    r(32, y + 22, 10, 10, C["berry"], 5)
    t(52, y + 32, name, 17, 600)
    t(52, y + 54, sub, 14, 400, C["ink2"])
    pw = 28 + 7.6 * len(swap)
    r(52, y + 68, pw, 30, C["canvas"], 15, C["hair"])
    t(52 + pw / 2, y + 88, swap, 14, 600, C["action"], anchor="middle")
    y += 124
r(16, 544, 358, 52, C["canvas"], 14, C["hair"])
t(32, 576, "Tell me what to change, like “no pasta, $40”", 15, 400, C["ink2"])
t(20, 624, "For 2 people · Change", 14, 600, C["action"])
button(16, 690, 358, "Get groceries")
tabbar("This week")
end()

# 2. Groceries: one button sends the whole list to the Walmart app.
phone(1, "2 · Groceries")
t(20, 96, "Groceries", 34, 700, family=RND)
t(20, 122, "15 packages for 3 dinners", 15, 400, C["ink2"])
button(16, 144, 358, "Send to Walmart cart", h=56)
t(20, 224, "Opens the Walmart app with these added to your cart,", 13, 400, C["ink2"])
t(20, 242, "on top of anything already there. You check out there.", 13, 400, C["ink2"])
r(16, 258, 358, 34, C["ctint"], 10)
t(30, 280, "Walmart may add a fee to orders under $35.", 13, 600, C["caution"])
items = [("Frozen chicken breasts", "1 × 2.5 lb bag"), ("Bell peppers", "2 × 1 pepper"),
         ("Yellow onions", "1 × 3 lb bag"), ("Flour tortillas", "1 × 10 count"),
         ("Taco seasoning", "2 × 1 oz packet"),
         ("+ 8 more", "salsa, cheese, beans, corn, eggs, peas, soy sauce, scallions")]
y = 312
for name, size in items:
    t(20, y + 18, name, 16, 600 if not name.startswith("+") else 400,
      C["ink"] if not name.startswith("+") else C["ink2"])
    t(20, y + 38, size, 13, 400, C["ink2"])
    r(20, y + 50, 350, 1, C["hair"])
    y += 52
button(16, 712, 358, "Use a shopping list instead", primary=False, h=44)
tabbar("Groceries")
end()

# 3. Sent: back from Walmart, nothing else to do in Pantry Plan.
phone(2, "3 · Sent")
t(20, 96, "Groceries", 34, 700, family=RND)
r(16, 124, 358, 150, C["soft"], 18)
r(36, 148, 28, 28, C["action"], 14)
t(50, 168, "✓", 16, 700, C["on"], anchor="middle")
t(76, 168, "Sent to your Walmart cart", 17, 600)
t(36, 204, "11:08 AM · 15 groceries", 14, 400, C["ink2"])
t(36, 228, "Pick a pickup time and check out in Walmart.", 14, 400, C["ink"])
t(36, 252, "Sending again adds another set.", 13, 400, C["ink2"])
button(16, 292, 358, "Open Walmart", primary=False)
t(20, 384, "Cooking this week", 20, 700, family=RND)
y = 400
for name in ["Sheet-pan chicken fajitas", "Chicken & black bean burrito bowls", "Egg fried rice"]:
    r(16, y, 358, 56, C["surface"], 14)
    t(32, y + 34, name, 16, 600)
    t(358, y + 34, "Steps ›", 14, 600, C["action"], anchor="end")
    y += 66
tabbar("Groceries")
end()

# 4. Next week: one question, then the next menu is built around it.
phone(3, "4 · Next week")
t(20, 96, "Next week", 34, 700, family=RND)
t(20, 122, "Which did you make?", 17, 600)
y = 140
for name, state in [("Sheet-pan chicken fajitas", "Loved it"), ("Chicken & black bean burrito bowls", "Made it"),
                    ("Egg fried rice", "Skipped")]:
    r(16, y, 358, 92, C["surface"], 18)
    t(32, y + 30, name, 16, 600)
    for k, chip in enumerate(["Loved it", "Made it", "Skipped"]):
        cx = 32 + k * 104
        on = chip == state
        r(cx, y + 46, 94, 32, C["action"] if on else C["canvas"], 16, None if on else C["hair"])
        t(cx + 47, y + 67, chip, 14, 600, C["on"] if on else C["ink2"], anchor="middle")
    y += 104
r(16, 464, 358, 84, C["ctint"], 16)
t(32, 494, "Still at home from this week", 15, 600, C["caution"])
t(32, 518, "4 tortillas · half a jar of salsa · rice", 14, 400, C["ink"])
t(20, 590, "Fajitas stays. The skipped fried rice is swapped,", 14, 400, C["ink2"])
t(20, 610, "and leftovers are used first.", 14, 400, C["ink2"])
button(16, 690, 358, "Plan next week")
tabbar("This week")
end()

total_w = 4 * W + 3 * GAP
svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{total_w}" height="{H}" viewBox="0 0 {total_w} {H}">'
       + "".join(out) + "</svg>")
sys.stdout.write(svg)
