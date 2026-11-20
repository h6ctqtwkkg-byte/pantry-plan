"""Build the PDF and storefront graphics from the Starter Pack menu."""

import json
import subprocess
from tempfile import TemporaryDirectory
from collections import Counter
from html import escape
from math import ceil
from pathlib import Path

from reportlab.lib.colors import HexColor, white
from reportlab.lib.styles import ParagraphStyle
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen import canvas
from reportlab.platypus import Paragraph


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = ROOT / "output" / "pdf"
MENU = json.loads((HERE / "menu.json").read_text())
INGREDIENTS = MENU["ingredients"]
WEEKS = MENU["weeks"]
WIDTH, HEIGHT = 612, 792
LEFT, BODY = 54, 504
INK = HexColor("#1E2430")
MUTED = HexColor("#53596A")
NAVY = HexColor("#283D63")
OAT = HexColor("#FAF8F2")
LINE = HexColor("#D9D4C8")
GOLD = HexColor("#E3AE2F")

for name, file in [
    ("Title", "Georgia.ttf"),
    ("Body", "Arial.ttf"),
    ("Strong", "Arial Bold.ttf"),
]:
    pdfmetrics.registerFont(TTFont(name, Path("/System/Library/Fonts/Supplemental") / file))


def label(page, text, x, top, size=12, font="Body", color=INK):
    page.setFont(font, size)
    page.setFillColor(color)
    page.drawString(x, HEIGHT - top - size, text)


def paragraph(page, text, x, top, width=BODY, size=15, font="Body", color=INK):
    block = Paragraph(
        escape(text),
        ParagraphStyle("pack", fontName=font, fontSize=size, leading=size * 1.35, textColor=color),
    )
    _, height = block.wrap(width, HEIGHT)
    block.drawOn(page, x, HEIGHT - top - height)
    return top + height


def rect(page, x, top, width, height, color):
    page.setFillColor(color)
    page.rect(x, HEIGHT - top - height, width, height, stroke=0, fill=1)


def rule(page, x, top, width):
    page.setStrokeColor(LINE)
    page.setLineWidth(0.65)
    page.line(x, HEIGHT - top, x + width, HEIGHT - top)


def header(page, context, number):
    label(page, "PANTRY PLAN", LEFT, 29, 10, "Strong", NAVY)
    label(page, context, LEFT + 104, 29, 10, color=MUTED)
    rule(page, LEFT, 53, BODY)
    rule(page, LEFT, 739, BODY)
    label(page, "STARTER PACK  /  DINNERS FOR TWO", LEFT, 750, 9, "Strong", MUTED)
    label(page, str(number), WIDTH - LEFT - 12, 750, 10, "Strong", NAVY)


def title(page, text):
    return paragraph(page, text, LEFT, 69, size=33, font="Title")


def quantity(id_, value):
    _, unit, _, _ = INGREDIENTS[id_]
    if unit == "count":
        return str(value)
    if unit == "can":
        return f"{value} {'can' if value == 1 else 'cans'}"
    if id_ == "seasoning" and value == 0.5:
        return "1/2 packet"
    return f"{value} {unit}"


def build_lists():
    reserve = WEEKS[0]["reserve"]
    lists = []
    for index, week in enumerate(WEEKS):
        needs = Counter()
        for recipe in week["recipes"]:
            needs.update(recipe["amounts"])
        assert set(needs) == set(week["marketOrder"])
        rows = {}
        for id_ in week["marketOrder"]:
            name, _, pack_size, pack_label = INGREDIENTS[id_]
            on_hand = reserve.get(id_, 0) if index else 0
            packs = ceil(max(needs[id_] - on_hand, 0) / pack_size)
            if index == 0:
                assert packs * pack_size - needs[id_] >= reserve.get(id_, 0), name
            elif id_ in reserve:
                assert on_hand == needs[id_], name
            rows[id_] = (name, quantity(id_, needs[id_]), f"{packs} × {pack_label}" if packs else "Saved from week 1")
        lists.append(rows)
    return lists


def note(page, heading, text, y):
    label(page, heading, LEFT, y, 12, "Strong", NAVY)
    return paragraph(page, text, LEFT, y + 19, size=13) + 13


def cover(page):
    rect(page, 0, 0, WIDTH, 256, OAT)
    rect(page, LEFT, 52, 32, 5, GOLD)
    label(page, "PANTRY PLAN", LEFT, 69, 12, "Strong", NAVY)
    label(page, "Dinner Starter Pack", LEFT, 103, 45, "Title")
    paragraph(page, "Two weeks. Three dinners each. Made for two.", LEFT, 173, size=20, color=NAVY)
    page.bookmarkPage("start")
    page.addOutlineEntry("Start here", "start")
    for index, week in enumerate(WEEKS):
        x = LEFT + index * 253
        y = 277
        label(page, f"Week {index + 1}", x, y, 20, "Title")
        y += 34
        for night, recipe in enumerate(week["recipes"], 1):
            top = y
            y = paragraph(page, recipe["title"], x, top, width=233, size=14, color=NAVY) + 4
            page.linkRect("", f"recipe{index + 1}-{night}", (x, HEIGHT - y, x + 233, HEIGHT - top))
        label(page, "Open the shopping list  ›", x, 396, 11, "Strong", NAVY)
        page.linkRect("", f"week{index + 1}", (x, HEIGHT - 419, x + 176, HEIGHT - 392), relative=0)
    rule(page, LEFT, 428, BODY)
    y = note(page, "1. Shop your pantry", "Compare the amounts you need with what you have. Buy enough whole packages to cover the difference.", 449)
    y = note(page, "2. Save a few ingredients for next week", "Follow the storage notes on the lists. Use the amounts you actually saved when you shop for week 2.", y)
    y = note(page, "3. Check the package and shelf price", "Sizes vary by store. Use the amount needed to choose your package count. For a budget check, add the prices of the full packages you’ll buy.", y)
    label(page, "Food storage and reheating", LEFT, y, 12, "Strong", NAVY)
    y = paragraph(page, "Refrigerate cooked leftovers in shallow containers within 2 hours, or within 1 hour above 90°F (32°C). Use refrigerated leftovers within 4 days and reheat to 165°F (74°C).", LEFT, y + 18, size=12)
    for x, caption, url in [
        (LEFT, "Food safety guidance", "https://www.foodsafety.gov/keep-food-safe/4-steps-to-food-safety"),
        (LEFT + 125, "Cold storage chart", "https://www.foodsafety.gov/food-safety-charts/cold-food-storage-charts"),
    ]:
        label(page, caption, x, y + 5, 10, "Strong", NAVY)
        page.linkURL(url, (x, HEIGHT - y - 21, x + pdfmetrics.stringWidth(caption, "Strong", 10), HEIGHT - y))
    assert y + 21 <= 748, y
    page.showPage()


def table(page, rows, x, y, width=BODY):
    rect(page, x, y, width, 27, OAT)
    for column, text in [(11, "GROCERY"), (width * 0.49, "YOU NEED"), (width * 0.69, "BUY / CHECK")]:
        label(page, text, x + column, y + 7, 9, "Strong", NAVY)
    y += 27
    for name, amount, buy in rows:
        page.setStrokeColor(MUTED)
        page.rect(x + 11, HEIGHT - y - 16, 8, 8, stroke=1, fill=0)
        label(page, name, x + 27, y + 4, 12.5)
        label(page, amount, x + width * 0.49, y + 4, 12.5)
        label(page, buy, x + width * 0.69, y + 4, 12.5)
        y += 24
        rule(page, x, y, width)
    return y


def shopping(page, week, rows, index):
    header(page, f"WEEK {index}", 2 + (index - 1) * 4)
    page.bookmarkPage(f"week{index}")
    page.addOutlineEntry(f"Week {index} shopping list", f"week{index}")
    y = title(page, f"Week {index} shopping list")
    y = paragraph(page, week["pantry"], LEFT, y + 8, size=14) + 18
    y = table(page, rows.values(), LEFT, y) + 17
    label(page, "Dinner budget $ __________", LEFT, y, 11, "Strong", NAVY)
    label(page, "Package subtotal $ __________", LEFT + 220, y, 11, "Strong", NAVY)
    y += 33
    if index == 1:
        reserve = "; ".join(
            f"{quantity(id_, amount)} {INGREDIENTS[id_][0].lower()}"
            for id_, amount in week["reserve"].items()
        )
        y = note(page, "Set aside for week 2", f"{reserve}. {week['setAside']}", y)
    else:
        y = note(page, "Portion the turkey", week["setAside"], y)
    y = note(page, "Use up what’s left", week["useUp"], y)
    assert y < 738, y
    page.showPage()


def recipe_content(page, recipe, y):
    label(page, "INGREDIENTS", LEFT, y, 10, "Strong", NAVY)
    y += 22
    for id_, amount in recipe["amounts"].items():
        name = INGREDIENTS[id_][0]
        label(page, quantity(id_, amount), LEFT, y, 14, "Strong")
        label(page, name, LEFT + 105, y, 14)
        y += 25
        rule(page, LEFT, y, BODY)
    if recipe.get("basics"):
        y = paragraph(page, f"From the kitchen: {recipe['basics']}.", LEFT, y + 10, size=12, color=MUTED)
    y += 21
    label(page, "COOKING STEPS", LEFT, y, 10, "Strong", NAVY)
    y += 22
    for index, step in enumerate(recipe["steps"], 1):
        label(page, f"{index}.", LEFT, y, 15, "Strong", NAVY)
        y = paragraph(page, step, LEFT + 27, y, width=BODY - 27) + 12
    return y


def recipe_page(page, recipe, week, night):
    header(page, f"WEEK {week}  /  DINNER {night}", 2 + (week - 1) * 4 + night)
    key = f"recipe{week}-{night}"
    page.bookmarkPage(key)
    page.addOutlineEntry(recipe["title"], key, level=1)
    y = title(page, recipe["title"])
    label(page, "SERVES 2", LEFT, y + 9, 10, "Strong", MUTED)
    y = recipe_content(page, recipe, y + 43)
    assert y < 738, (recipe["title"], y)
    page.showPage()


def storefront(rows, source):
    page = canvas.Canvas(str(source), pagesize=(WIDTH, HEIGHT))
    rect(page, 0, 0, WIDTH, HEIGHT, OAT)
    rect(page, LEFT, 79, 37, 5, GOLD)
    label(page, "PANTRY PLAN", LEFT, 103, 15, "Strong", NAVY)
    label(page, "Dinner", LEFT, 152, 59, "Title")
    label(page, "Starter Pack", LEFT, 220, 59, "Title")
    paragraph(page, "Two weeks of dinners for two", LEFT, 320, size=23, color=NAVY)
    rule(page, LEFT, 389, BODY)
    for index, line in enumerate(["6 recipe cards", "2 whole-package shopping lists", "A pantry check and a plan for extras"]):
        label(page, line, LEFT, 426 + index * 53, 19)
    page.showPage()

    rect(page, 0, 0, WIDTH, HEIGHT, OAT)
    rect(page, 27, 27, WIDTH - 54, HEIGHT - 54, white)
    label(page, "PANTRY PLAN  /  PREVIEW", LEFT, 45, 11, "Strong", NAVY)
    recipe = WEEKS[0]["recipes"][0]
    y = paragraph(page, recipe["title"], LEFT, 72, size=28, font="Title")
    label(page, "SERVES 2", LEFT, y + 6, 10, "Strong", MUTED)
    y = recipe_content(page, recipe, y + 34)
    label(page, "FROM THE WEEK 1 SHOPPING LIST", LEFT, y + 5, 10, "Strong", NAVY)
    y = table(page, [rows[id_] for id_ in ("chicken", "rice", "blackBeans")], LEFT, y + 24)
    assert y < 745, y
    page.showPage()
    page.save()


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    page = canvas.Canvas(str(OUT / "Pantry Plan Dinner Starter Pack.pdf"), pagesize=(WIDTH, HEIGHT))
    page.setTitle("Pantry Plan Dinner Starter Pack")
    page.setAuthor("Pantry Plan")
    lists = build_lists()
    cover(page)
    for week_number, (week, rows) in enumerate(zip(WEEKS, lists), 1):
        shopping(page, week, rows, week_number)
        for night, recipe in enumerate(week["recipes"], 1):
            recipe_page(page, recipe, week_number, night)
    page.save()
    with TemporaryDirectory() as temp:
        source = Path(temp) / "storefront.pdf"
        storefront(lists[0], source)
        for number, name in enumerate(("storefront-cover", "sample-recipe"), 1):
            subprocess.run(
                ["pdftoppm", "-f", str(number), "-l", str(number), "-r", "144", "-png", "-singlefile", str(source), str(HERE / name)],
                check=True,
            )


if __name__ == "__main__":
    main()
