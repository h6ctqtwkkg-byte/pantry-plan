import XCTest
@testable import PantryPlan

@MainActor
final class ShoppingFlowTests: XCTestCase {
    func testCookingPortionsScaleWithoutTurningFractionsIntoWholeCans() throws {
        let catalog = SampleData.catalog
        let expectedSeasoning = [1: "1/6 packet", 2: "1/3 packet", 4: "2/3 packet", 8: "1 1/3 packets"]
        for people in [1, 2, 4, 8] {
            let dinner = try XCTUnwrap(expandSlots(catalog, ["turkey-chili"], people: people).catalog.recipes.first)
            let portions = fractionalCookingAmounts(for: dinner, in: catalog)
            XCTAssertEqual(portions["chili-seasoning"], expectedSeasoning[people])
            let uses = dinnerIngredientUses([dinner], catalog: catalog)
            XCTAssertEqual(uses["chili-seasoning"]?.first?.cookingAmount, expectedSeasoning[people])
        }
        let solo = try XCTUnwrap(expandSlots(catalog, ["bean-quesadillas"], people: 1).catalog.recipes.first)
        XCTAssertEqual(fractionalCookingAmounts(for: solo, in: catalog)["black-beans"], "1/4 can")
        XCTAssertEqual(solo.ingredients.first { $0.ingredientId == "tortillas" }?.qty, 2)
        let whole = try XCTUnwrap(expandSlots(catalog, ["bean-quesadillas"], people: 4).catalog.recipes.first)
        XCTAssertTrue(fractionalCookingAmounts(for: whole, in: catalog).isEmpty)
        let shopping = try basketForSlots(catalog, slots: ["bean-quesadillas"], people: 1, budgetCents: 6000, pantry: [:])
        XCTAssertEqual(shopping.lines.first { $0.ingredientId == "black-beans" }?.packages, 1)
    }

    func testCookingPortionsUseMatchingSourceIncludingAdaptedRecipes() throws {
        var catalog = SampleData.catalog
        var adapted = try XCTUnwrap(catalog.recipes.first { $0.id == "bean-quesadillas" })
        adapted.id = "ai-portion-test"
        adapted.servings = 3
        catalog.recipes.append(adapted)
        var dinner = try XCTUnwrap(expandSlots(catalog, [adapted.id], people: 1).catalog.recipes.first)
        XCTAssertEqual(fractionalCookingAmounts(for: dinner, in: catalog)["black-beans"], "1/3 can")
        let beans = try XCTUnwrap(dinner.ingredients.firstIndex { $0.ingredientId == "black-beans" })
        dinner.ingredients[beans].qty = 2
        XCTAssertNil(fractionalCookingAmounts(for: dinner, in: catalog)["black-beans"])
        XCTAssertTrue(fractionalCookingAmounts(for: dinner, in: SampleData.catalog).isEmpty)
    }

    func testShoppingRoundsCombinedPortionsOnceAndSubtractsPantry() throws {
        var catalog = SampleData.catalog
        let quesadillas = "bean-quesadillas"
        var adapted = try XCTUnwrap(catalog.recipes.first { $0.id == quesadillas })
        adapted.id = "ai-portion-test"
        adapted.servings = 3
        catalog.recipes.append(adapted)

        let withinOneCan = [quesadillas, quesadillas, adapted.id] // 1/4 + 1/4 + 1/3
        let pantry = ["black-beans": 1]
        let covered = try basketForSlots(catalog, slots: withinOneCan, people: 1, budgetCents: 6000, pantry: pantry)
        XCTAssertEqual(covered.line("black-beans").needed, 1)
        XCTAssertEqual(covered.line("black-beans").pantryUsed, 1)
        XCTAssertEqual(covered.line("black-beans").toBuy, 0)

        let overOneCan = try basketForSlots(catalog, slots: withinOneCan + [quesadillas],
                                          people: 1, budgetCents: 6000, pantry: pantry)
        XCTAssertEqual(overOneCan.line("black-beans").needed, 2)
        XCTAssertEqual(overOneCan.line("black-beans").toBuy, 1)
        XCTAssertEqual(overOneCan.line("black-beans").lineTotalCents, 89)

        let exactCan = try basketForSlots(catalog, slots: Array(repeating: adapted.id, count: 3),
                                        people: 1, budgetCents: 6000, pantry: [:])
        XCTAssertEqual(exactCan.line("black-beans").packages, 1)
    }

    func testCombinedPortionsUseTheSameBasketForPlanningAndSavedWeeks() throws {
        let model = AppModel(url: nil)
        let recipeID = "bean-quesadillas"
        for recipe in model.sample.recipes where recipe.id != recipeID { model.setAllowed(recipe.id, false) }
        model.setPeople(1)
        model.setDinners(2)
        model.budgetText = "10.46"
        model.commitBudget()

        let result = try XCTUnwrap(model.runPlanner())
        XCTAssertEqual(result.status, .within)
        XCTAssertEqual(result.slots, [recipeID, recipeID])
        let basket = try XCTUnwrap(model.currentBasket)
        XCTAssertEqual(result.basket, basket)
        XCTAssertEqual(basket.totals.subtotalCents, 1046)
        let beans = basket.line("black-beans")
        XCTAssertEqual(beans.packages, 1)

        let createdAt = try XCTUnwrap(model.data.plan?.createdAt)
        try model.saveShoppingPackPrice(for: beans, planCreatedAt: createdAt, packsText: "1", priceText: "1.25")
        let packPrice = try XCTUnwrap(model.shoppingPackPrice(for: beans))
        let key = shoppingCheckKey(beans, model.product(beans.ingredientId), packPrice: packPrice)
        model.setChecked(key, true)
        let saved = try model.saveWeek(named: "Quesadilla week")
        let restored = AppModel(url: nil)
        try restored.importBackup(model.exportBackup())
        let restoredWeek = try XCTUnwrap(restored.data.weeks.first)
        XCTAssertEqual(restoredWeek, saved)
        XCTAssertEqual(try weekBasket(restoredWeek), basket)
        XCTAssertEqual(restoredWeek.packPrices?[beans.ingredientId], packPrice)
        XCTAssertEqual(restoredWeek.checks[key], true)

        var legacyWeek = saved
        legacyWeek.packPrices = nil
        for index in legacyWeek.catalog.recipes.indices {
            for item in legacyWeek.catalog.recipes[index].ingredients.indices {
                legacyWeek.catalog.recipes[index].ingredients[item].partialUnit = nil
            }
        }
        XCTAssertEqual(try weekBasket(validateWeek(legacyWeek)).line("black-beans").packages, 2)
    }

    private func savedRicePlan(_ model: AppModel) throws -> SavedWeek {
        for recipe in model.sample.recipes where recipe.id != "egg-fried-rice" {
            model.setAllowed(recipe.id, false)
        }
        model.setPeople(2)
        model.setDinners(2)
        _ = try XCTUnwrap(model.runPlanner())
        let line = try XCTUnwrap(model.currentBasket?.purchaseLines.first)
        model.setChecked(checkKey(line, model.product(line.ingredientId)), true)
        return try model.saveWeek(named: "Rice week")
    }

    func testReusingWeekUsesCurrentInputsAndPreservesSnapshot() throws {
        let model = AppModel(url: nil)
        let saved = try savedRicePlan(model)
        model.setPeople(4)
        model.setDinners(3)
        model.budgetText = "25"
        model.setPriceMode(.recorded)
        try model.savePrice("rice", packageText: "400", priceText: "3.17", seenOn: Date(), store: "Example grocer")
        model.setPantryText("rice", "250")
        let before = model.data

        let preview = try model.previewSavedPlan(saved.id)
        XCTAssertEqual(model.data, before)
        XCTAssertEqual(preview.slots, ["egg-fried-rice", "egg-fried-rice"])
        XCTAssertEqual(preview.people, 4)
        XCTAssertEqual(preview.mode, .recorded)
        XCTAssertEqual(preview.basket.budget.budgetCents, 2500)
        let rice = try XCTUnwrap(preview.basket.lines.first { $0.ingredientId == "rice" })
        XCTAssertEqual(rice.needed, 600)
        XCTAssertEqual(rice.pantryUsed, 250)
        XCTAssertEqual(rice.toBuy, 350)
        XCTAssertEqual(rice.lineTotalCents, 317)
        XCTAssertNil(preview.basket.totals.subtotalCents)

        model.setPantryText("rice", "100")
        XCTAssertThrowsError(try model.useSavedPlan(preview))
        XCTAssertEqual(model.data.plan, before.plan)
        XCTAssertEqual(model.data.checks, before.checks)
        let updated = try model.previewSavedPlan(saved.id)
        try model.useSavedPlan(updated)
        XCTAssertEqual(model.currentBasket, updated.basket)
        XCTAssertEqual(model.data.settings.dinners, 2)
        XCTAssertEqual(model.data.weeks, [saved])
        XCTAssertFalse(saved.checks.isEmpty)
        XCTAssertTrue(model.data.checks.isEmpty)
    }

    func testUnavailableDinnersNeedExplicitReplacements() throws {
        let model = AppModel(url: nil)
        let saved = try savedRicePlan(model)
        model.setAllowed("lentil-soup", true)
        model.setAllowed("egg-fried-rice", false)
        XCTAssertThrowsError(try model.previewSavedPlan(saved.id))
        XCTAssertThrowsError(try model.previewSavedPlan(saved.id, replacements: [0: "lentil-soup"]))
        let replacements = [0: "lentil-soup", 1: "lentil-soup"]
        XCTAssertEqual(try model.previewSavedPlan(saved.id, replacements: replacements).slots, ["lentil-soup", "lentil-soup"])
        model.setPantryText("rice", "1.5")
        XCTAssertThrowsError(try model.previewSavedPlan(saved.id, replacements: replacements))
        model.setPantryText("rice", "")
        model.budgetText = "n/a"
        XCTAssertThrowsError(try model.previewSavedPlan(saved.id, replacements: replacements))
        XCTAssertEqual(model.data.weeks, [saved])
    }

    func testShoppingPackPricePersistsSeparatelyFromRecordedPrices() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("data.json")
        let model = AppModel(url: url)
        _ = try savedRicePlan(model)
        let createdAt = try XCTUnwrap(model.data.plan?.createdAt)
        let line = try XCTUnwrap(model.currentBasket?.purchaseLines.first { $0.ingredientId == "rice" })

        try model.saveShoppingPackPrice(for: line, planCreatedAt: createdAt, packsText: "2", priceText: "3.50")
        XCTAssertEqual(model.shoppingPackPrice(for: line)?.totalCents, 700)
        XCTAssertNil(model.data.priceBook["rice"])
        XCTAssertEqual(model.currentBasket?.purchaseLines.first { $0.ingredientId == "rice" }, line)

        let reopened = AppModel(url: url)
        XCTAssertEqual(reopened.shoppingPackPrice(for: line), model.shoppingPackPrice(for: line))
        var invalid = reopened.data
        invalid.plan?.packPrices?["rice"] = ShoppingPackPrice(amountNeeded: line.toBuy, packs: 0, pricePerPackCents: 350)
        XCTAssertThrowsError(try validateData(invalid, catalog: reopened.sample))
        try reopened.clearShoppingPackPrice(for: line, planCreatedAt: createdAt)
        XCTAssertNil(AppModel(url: url).shoppingPackPrice(for: line))
    }

    func testShoppingPackPriceRejectsStaleEditorsAndDoesNotCarryToReusedPlan() throws {
        let model = AppModel(url: nil)
        let saved = try savedRicePlan(model)
        let createdAt = try XCTUnwrap(model.data.plan?.createdAt)
        let line = try XCTUnwrap(model.currentBasket?.purchaseLines.first { $0.ingredientId == "rice" })
        try model.saveShoppingPackPrice(for: line, planCreatedAt: createdAt, packsText: "2", priceText: "3.50")

        model.setPeople(3)
        XCTAssertNil(model.shoppingPackPrice(for: line))
        XCTAssertThrowsError(try model.clearShoppingPackPrice(for: line, planCreatedAt: createdAt))
        model.setPeople(2)

        model.swap(dinner: 0, to: "turkey-pasta")
        let changedLine = try XCTUnwrap(model.currentBasket?.purchaseLines.first { $0.ingredientId == "rice" })
        XCTAssertLessThan(changedLine.toBuy, line.toBuy)
        // Less rice is needed. With no pack size the entry keeps its count, restated for the new amount.
        XCTAssertEqual(model.shoppingPackPrice(for: changedLine),
                       ShoppingPackPrice(amountNeeded: changedLine.toBuy, packs: 2, pricePerPackCents: 350))
        // An editor opened before the swap is still stale, and the stored entry is as it was entered.
        XCTAssertThrowsError(try model.saveShoppingPackPrice(for: line, planCreatedAt: createdAt, packsText: "2", priceText: "3.50"))
        XCTAssertEqual(model.data.plan?.packPrices?["rice"]?.amountNeeded, line.toBuy)
        model.undo()
        XCTAssertEqual(model.shoppingPackPrice(for: line)?.totalCents, 700)

        // A price entered for the smaller amount is not guessed at when more is needed again.
        model.swap(dinner: 0, to: "turkey-pasta")
        try model.saveShoppingPackPrice(for: changedLine, planCreatedAt: createdAt, packsText: "1", priceText: "2.00")
        model.undo()
        XCTAssertNil(model.shoppingPackPrice(for: line))
        try model.saveShoppingPackPrice(for: line, planCreatedAt: createdAt, packsText: "2", priceText: "3.50")

        let preview = try model.previewSavedPlan(saved.id)
        try model.useSavedPlan(preview)
        XCTAssertNil(model.shoppingPackPrice(for: line))
        XCTAssertThrowsError(try model.saveShoppingPackPrice(for: line, planCreatedAt: createdAt, packsText: "2", priceText: "3.50"))
    }

    func testGroupingAndShareKeepCheckIdentityAndUnknownPrices() throws {
        let model = AppModel(url: nil)
        model.setPriceMode(.recorded)
        try model.savePrice("rice", packageText: "400", priceText: "3.17", seenOn: Date(), store: "Example grocer")
        let catalog = model.priceCatalog
        let slots = ["egg-fried-rice", "egg-fried-rice"]
        let basket = try basketForSlots(catalog, slots: slots, people: 3, budgetCents: 2500, pantry: ["rice": 75])
        let expanded = try expandSlots(catalog, slots, people: 3).catalog.recipes
        let rice = try XCTUnwrap(basket.purchaseLines.first { $0.ingredientId == "rice" })
        let uses = try XCTUnwrap(dinnerIngredientUses(expanded)["rice"])
        XCTAssertEqual(uses.map(\.dinner), [1, 2])
        XCTAssertEqual(uses.map(\.quantity), [225, 225])
        XCTAssertEqual(uses.reduce(0) { $0 + $1.quantity }, rice.needed)
        let groups = shoppingDepartments(basket.purchaseLines)
        XCTAssertEqual(groups.map(\.department), [.dairy, .pantry, .frozen])
        XCTAssertEqual(Set(groups.flatMap(\.lines).map(\.ingredientId)), Set(basket.purchaseLines.map(\.ingredientId)))
        let riceKey = checkKey(rice, model.product("rice"))
        let list = shoppingListText(basket, mode: .recorded, productOf: { model.product($0, in: catalog) }) { $0 == riceKey }
        XCTAssertEqual(list.components(separatedBy: "\n").filter { $0.hasPrefix("[") }.count, basket.purchaseLines.count)
        XCTAssertTrue(list.contains("[x] \(rice.name) — 1 ×"))
        XCTAssertTrue(list.contains("Total incomplete: $3.17 known"))
        XCTAssertTrue(list.contains("package size unknown — Price unknown"))
        XCTAssertTrue(list.contains("Prices are previously recorded, not live."))
        XCTAssertFalse(list.contains("Example grocer"))
    }

    func testPackEstimateShareUsesOnlyCurrentListPrices() throws {
        let model = AppModel(url: nil)
        let catalog = model.priceCatalog
        let basket = try basketForSlots(catalog, slots: ["egg-fried-rice"], people: 2, budgetCents: 2500, pantry: [:])
        let rice = try XCTUnwrap(basket.purchaseLines.first { $0.ingredientId == "rice" })
        let eggs = try XCTUnwrap(basket.purchaseLines.first { $0.ingredientId == "eggs" })
        let ricePrice = ShoppingPackPrice(amountNeeded: rice.toBuy, packs: 2, pricePerPackCents: 317)
        // Entered when fewer eggs were needed, with no pack size: it cannot be trusted for more.
        let staleEggPrice = ShoppingPackPrice(amountNeeded: eggs.toBuy - 1, packs: 1, pricePerPackCents: 500)
        let estimate = ShoppingPackEstimate(lines: basket.purchaseLines, prices: ["rice": ricePrice, "eggs": staleEggPrice])

        XCTAssertEqual(estimate.knownSubtotalCents, 634)
        XCTAssertEqual(estimate.missingPriceCount, basket.purchaseLines.count - 1)
        XCTAssertNil(estimate.subtotalCents)
        let product = model.product("rice", in: catalog)
        let key = shoppingCheckKey(rice, product, packPrice: ricePrice)
        XCTAssertNotEqual(key, checkKey(rice, product))
        let changedCount = ShoppingPackPrice(amountNeeded: rice.toBuy, packs: 3, pricePerPackCents: 317)
        XCTAssertNotEqual(key, shoppingCheckKey(rice, product, packPrice: changedCount))

        let list = shoppingListText(basket, mode: .demo, productOf: { model.product($0, in: catalog) }, packEstimate: estimate) { $0 == key }
        XCTAssertTrue(list.contains("Your list prices."))
        XCTAssertFalse(list.contains("Demo prices"))
        XCTAssertTrue(list.contains("Total incomplete: $6.34 known"))
        XCTAssertTrue(list.contains("[x] \(rice.name) — 2 packs at $3.17 each — $6.34"))
        XCTAssertTrue(list.contains("[ ] \(eggs.name) — \(qtyText(eggs.toBuy, eggs.unit, ingredientID: eggs.ingredientId)) needed — Price unknown"))
        let budget = budgetVerdict(knownSubtotal: estimate.knownSubtotalCents,
                                   missingPriceCount: estimate.missingPriceCount, budgetCents: 500)
        XCTAssertEqual(budget.status, .overAtLeast)
        XCTAssertEqual(budget.overByCents, 134)
    }

    func testExtraGroceriesShareShowsSeparateTotalsAndPickupStatus() throws {
        let cereal = ExtraGrocery(id: "cereal", name: "Cereal", packs: 2, pricePerPackCents: 225)
        let fruit = ExtraGrocery(id: "fruit", name: "Fruit", packs: 1, pricePerPackCents: nil)
        let extras = [cereal, fruit]
        let totals = ExtraGroceryTotals(extras)
        XCTAssertEqual(totals.knownSubtotalCents, 450)
        XCTAssertEqual(totals.missingPriceCount, 1)
        XCTAssertNil(totals.subtotalCents)

        let catalog = SampleData.catalog
        let basket = try basketForSlots(catalog, slots: ["egg-fried-rice"], people: 2, budgetCents: 2500, pantry: [:])
        let dinnerTotal = try XCTUnwrap(basket.totals.subtotalCents)
        let list = shoppingListText(basket, mode: .demo, productOf: { id in
            catalog.ingredients.first { $0.id == id }!.product
        }, extras: extras) { $0 == cereal.checkKey }
        XCTAssertTrue(list.contains("Estimated dinner subtotal: \(formatCents(dinnerTotal))"))
        XCTAssertTrue(list.contains("Extra groceries\nExtras total incomplete. $4.50 known, 1 without prices"))
        XCTAssertTrue(list.contains("[x] Cereal — 2 packs at $2.25 each — $4.50"))
        XCTAssertTrue(list.contains("[ ] Fruit — 1 pack — Price unknown"))

        let extrasOnly = extraShoppingListText([cereal]) { _ in false }
        XCTAssertTrue(extrasOnly.contains("Extras subtotal $4.50"))
        XCTAssertFalse(extrasOnly.contains("dinner"))
        XCTAssertFalse(extrasOnly.contains("Demo prices"))
    }

    // MARK: A list that changes mid-trip

    /// Three dinners for two as the planner picks them: fried rice, quesadillas and breakfast wraps.
    private func starterPlan(_ model: AppModel) throws -> String {
        model.setPeople(2)
        model.setDinners(3)
        let result = try XCTUnwrap(model.runPlanner())
        XCTAssertEqual(result.slots, ["egg-fried-rice", "bean-quesadillas", "breakfast-wraps"])
        XCTAssertEqual(model.currentBasket?.totals.subtotalCents, 1822)
        return try XCTUnwrap(model.data.plan?.createdAt)
    }

    private func line(_ model: AppModel, _ id: String) throws -> BasketLine {
        try XCTUnwrap(model.currentBasket?.purchaseLines.first { $0.ingredientId == id })
    }

    func testCarriedPackPriceKeepsOnlyWhatCanBeTrusted() {
        let plain = ShoppingPackPrice(amountNeeded: 300, packs: 2, pricePerPackCents: 350)
        XCTAssertEqual(carriedPackPrice(plain, toBuy: 300), plain)
        XCTAssertEqual(carriedPackPrice(plain, toBuy: 150), ShoppingPackPrice(amountNeeded: 150, packs: 2, pricePerPackCents: 350))
        XCTAssertNil(carriedPackPrice(plain, toBuy: 301))
        XCTAssertNil(carriedPackPrice(plain, toBuy: 0))
        XCTAssertNil(carriedPackPrice(nil, toBuy: 300))

        let sized = ShoppingPackPrice(amountNeeded: 300, packs: 1, pricePerPackCents: 139, packQty: 454)
        XCTAssertEqual(carriedPackPrice(sized, toBuy: 500),
                       ShoppingPackPrice(amountNeeded: 500, packs: 2, pricePerPackCents: 139, packQty: 454))
        XCTAssertEqual(carriedPackPrice(sized, toBuy: 100),
                       ShoppingPackPrice(amountNeeded: 100, packs: 1, pricePerPackCents: 139, packQty: 454))
        // A deliberately larger count holds only for the amount it was entered for.
        let extra = ShoppingPackPrice(amountNeeded: 300, packs: 3, pricePerPackCents: 139, packQty: 454)
        XCTAssertEqual(carriedPackPrice(extra, toBuy: 300)?.packs, 3)
        XCTAssertEqual(carriedPackPrice(extra, toBuy: 301)?.packs, 1)
    }

    func testChecksSurviveASwapAndTheListSaysWhatChanged() throws {
        let model = AppModel(url: nil)
        _ = try starterPlan(model)
        model.setPickedUp(try line(model, "tortillas"), true)
        model.setPickedUp(try line(model, "black-beans"), true)
        XCTAssertTrue(model.listNotice.isEmpty)
        let marks = model.data.checks

        model.swap(dinner: 2, to: "chicken-rice-bowls")
        XCTAssertEqual(model.currentBasket?.totals.subtotalCents, 2610)
        XCTAssertEqual(model.data.checks, marks, "a swap rewrites no marks")
        XCTAssertTrue(model.pickup(for: try line(model, "tortillas")).isPickedUp)
        let beans = model.pickup(for: try line(model, "black-beans"))
        XCTAssertEqual(beans, ShoppingPickup(inCart: 1, needed: 2))
        XCTAssertEqual(beans.note, "1 of 2 in your cart")
        XCTAssertFalse(model.pickup(for: try line(model, "chicken-breast")).isPickedUp)
        XCTAssertEqual(model.listNotice, ["Black beans: now 2 packs. You have 1 in your cart.", "New: Chicken breast."])

        // Picking up the second can completes it.
        model.setPickedUp(try line(model, "black-beans"), true)
        XCTAssertTrue(model.pickup(for: try line(model, "black-beans")).isPickedUp)

        // Undo puts the list back. Both are still picked up and the notice is gone.
        model.undo()
        XCTAssertEqual(model.currentBasket?.totals.subtotalCents, 1822)
        XCTAssertTrue(model.pickup(for: try line(model, "tortillas")).isPickedUp)
        let undone = model.pickup(for: try line(model, "black-beans"))
        XCTAssertEqual(undone, ShoppingPickup(inCart: 2, needed: 1))
        XCTAssertEqual(undone.note, "2 in your cart, 1 needed now")
        XCTAssertTrue(model.listNotice.isEmpty)

        // Unchecking means none are in the cart, whatever was marked earlier.
        model.setPickedUp(try line(model, "black-beans"), false)
        XCTAssertEqual(model.pickup(for: try line(model, "black-beans")), ShoppingPickup(inCart: 0, needed: 1))
        model.swap(dinner: 2, to: "chicken-rice-bowls")
        XCTAssertEqual(model.pickup(for: try line(model, "black-beans")), ShoppingPickup(inCart: 0, needed: 2))
        XCTAssertEqual(model.listNotice, ["New: Chicken breast."])
        model.dismissListNotice()
        XCTAssertTrue(model.listNotice.isEmpty)
    }

    func testKeepingDinnersRescalesTheListAndCarriesPickupAndPrices() throws {
        let model = AppModel(url: nil)
        let createdAt = try starterPlan(model)
        model.swap(dinner: 2, to: "chicken-rice-bowls")
        model.setPantryText("rice", "100")
        let rice = try line(model, "rice")
        XCTAssertEqual(rice.toBuy, 200)
        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "", priceText: "1.39",
                                        packSizeText: "16", packageWeightUnit: .ounces)
        model.setPickedUp(rice, true)
        model.setPickedUp(try line(model, "tortillas"), true)
        let original = try XCTUnwrap(model.data.plan)
        let marks = model.data.checks

        model.setPeople(4)
        XCTAssertTrue(model.planIsStale)
        XCTAssertTrue(model.canKeepDinnersForNewHousehold)
        model.setDinners(4)
        XCTAssertFalse(model.canKeepDinnersForNewHousehold)
        model.keepDinnersForNewHousehold()
        XCTAssertEqual(model.data.plan, original)
        model.setDinners(3)

        model.keepDinnersForNewHousehold()

        XCTAssertFalse(model.planIsStale)
        XCTAssertNil(model.planError)
        XCTAssertEqual(model.data.plan?.slots, original.slots)
        XCTAssertEqual(model.data.plan?.past, original.past)
        XCTAssertEqual(model.data.plan?.people, 4)
        XCTAssertEqual(model.data.checks, marks)
        XCTAssertEqual(model.currentBasket?.totals.subtotalCents, 3398)
        XCTAssertTrue(model.pickup(for: try line(model, "tortillas")).isPickedUp)
        let resizedRice = try line(model, "rice")
        XCTAssertEqual(resizedRice.toBuy, 500)
        XCTAssertEqual(model.shoppingPackPrice(for: resizedRice)?.packs, 2)
        XCTAssertEqual(model.shoppingPackPrice(for: resizedRice)?.pricePerPackCents, 139)
        XCTAssertEqual(model.pickup(for: resizedRice), ShoppingPickup(inCart: 1, needed: 2))
        XCTAssertTrue(model.listNotice.contains("White rice: now 2 packs. You have 1 in your cart."))
    }

    func testSavedPlanHouseholdChoiceChangesOnlyThePreviewUntilApplied() throws {
        let model = AppModel(url: nil)
        let saved = try savedRicePlan(model)
        let before = model.data
        let original = try model.previewSavedPlan(saved.id)
        let reviewed = try model.previewSavedPlan(saved.id, people: 4)

        XCTAssertEqual(model.data, before)
        XCTAssertEqual(reviewed.slots, original.slots)
        XCTAssertEqual(reviewed.people, 4)
        XCTAssertEqual(reviewed.basket.lines.first { $0.ingredientId == "rice" }?.needed, 600)
        XCTAssertThrowsError(try model.useSavedPlan(reviewed, people: 3))
        XCTAssertEqual(model.data, before)

        try model.useSavedPlan(reviewed, people: 4)
        XCTAssertEqual(model.data.settings.people, 4)
        XCTAssertEqual(model.data.plan?.people, 4)
        XCTAssertEqual(model.currentBasket, reviewed.basket)
        XCTAssertEqual(model.data.weeks, before.weeks)
    }

    func testPantryShortcutAndReviewBringUsedUpRiceBackToTheList() throws {
        let model = AppModel(url: nil)
        _ = try starterPlan(model)
        model.swap(dinner: 2, to: "chicken-rice-bowls")
        XCTAssertEqual(model.currentBasket?.totals.subtotalCents, 2610)
        model.markPantryEnoughForPlan("rice")
        XCTAssertEqual(model.data.pantry["rice"], 300)
        XCTAssertEqual(model.pantryText["rice"], "300")
        XCTAssertEqual(model.currentBasket?.totals.subtotalCents, 2411)
        model.setPantryText("pasta", "454")
        let saved = try model.saveWeek(named: "Rice bowls week")
        let beforeReview = model.data
        var review = PantryReview()

        let withRice = try model.previewSavedPlan(saved.id, pantryReview: review)
        XCTAssertEqual(withRice.basket.pantryUsage.map(\.ingredientId), ["rice"])
        XCTAssertEqual(withRice.basket.pantryUsage.first?.used, 300)
        XCTAssertThrowsError(try model.useSavedPlan(withRice, pantryReview: review))
        XCTAssertEqual(model.data, beforeReview)

        review.choose(.usedUp, for: "rice", amount: 300)
        let withoutRice = try model.previewSavedPlan(saved.id, pantryReview: review)
        XCTAssertEqual(withoutRice.basket.totals.subtotalCents, 2610)
        XCTAssertEqual(withoutRice.basket.purchaseLines.first { $0.ingredientId == "rice" }?.toBuy, 300)
        XCTAssertEqual(model.data, beforeReview, "Leaving the review before apply changes nothing")

        model.setPantryText("rice", "301")
        XCTAssertThrowsError(try model.useSavedPlan(withoutRice, pantryReview: review))
        XCTAssertEqual(model.data.pantry["rice"], 301, "A stale decision must not delete a newer amount")
        model.setPantryText("rice", "300")
        try model.useSavedPlan(withoutRice, pantryReview: review)
        XCTAssertEqual(model.data.pantry, ["pasta": 454])
        XCTAssertEqual(model.pantryText["rice"], "")
        XCTAssertEqual(model.currentBasket, withoutRice.basket)
        XCTAssertEqual(model.data.weeks, beforeReview.weeks)
    }

    func testNewPlanReviewRequiresConfirmingPantryUsedByTheUpdatedPlan() throws {
        let model = AppModel(url: nil)
        model.setDinners(1)
        let allowed = ["egg-fried-rice", "bean-quesadillas"]
        for recipe in model.sample.recipes where !allowed.contains(recipe.id) {
            model.setAllowed(recipe.id, false)
        }
        let quesadillaPantry = ["tortillas": 4, "black-beans": 1, "cheese": 100, "salsa": 75]
        for (id, amount) in quesadillaPantry { model.setPantryText(id, String(amount)) }
        model.setPantryText("rice", "150")
        let initial = try XCTUnwrap(model.previewNewPlan())
        XCTAssertEqual(initial.slots, ["bean-quesadillas"])
        let beforeReview = model.data
        var review = PantryReview()
        for (id, amount) in quesadillaPantry { review.choose(.usedUp, for: id, amount: amount) }

        let replanned = try XCTUnwrap(model.previewNewPlan(pantryReview: review))
        XCTAssertEqual(replanned.slots, ["egg-fried-rice"])
        XCTAssertEqual(replanned.basket?.pantryUsage.map(\.ingredientId), ["rice"])
        XCTAssertNil(model.runPlanner(pantryReview: review, reviewed: replanned))
        XCTAssertEqual(model.data, beforeReview)

        review.choose(.stillHave, for: "rice", amount: 150)
        XCTAssertEqual(model.runPlanner(pantryReview: review, reviewed: replanned), replanned)
        XCTAssertEqual(model.data.pantry, ["rice": 150])
        XCTAssertEqual(model.currentBasket, replanned.basket)
    }

    func testListPricesFollowASwapWhenTheyCanBeTrusted() throws {
        let model = AppModel(url: nil)
        let createdAt = try starterPlan(model)
        // Eggs: 10 needed, priced as 1 pack with no size, and picked up.
        let eggs = try line(model, "eggs")
        XCTAssertEqual(eggs.toBuy, 10)
        try model.saveShoppingPackPrice(for: eggs, planCreatedAt: createdAt, packsText: "1", priceText: "2.79")
        model.setPickedUp(eggs, true)
        // Rice: 150 g needed, priced with a 100 g pack, so 2 packs, and picked up.
        let rice = try line(model, "rice")
        try model.saveShoppingPackPrice(for: rice, planCreatedAt: createdAt, packsText: "", priceText: "1.00",
                                        packSizeText: "100")
        model.setPickedUp(rice, true)
        // Tortillas: 8 needed, priced as 1 pack with no size.
        try model.saveShoppingPackPrice(for: try line(model, "tortillas"), planCreatedAt: createdAt, packsText: "1",
                                        priceText: "2.50")
        let entered = model.data.plan?.packPrices

        // Rice bowls instead of wraps: fewer eggs and tortillas, more rice.
        model.swap(dinner: 2, to: "chicken-rice-bowls")
        let fewerEggs = try line(model, "eggs")
        XCTAssertEqual(fewerEggs.toBuy, 4)
        XCTAssertEqual(model.shoppingPackPrice(for: fewerEggs),
                       ShoppingPackPrice(amountNeeded: 4, packs: 1, pricePerPackCents: 279))
        XCTAssertTrue(model.pickup(for: fewerEggs).isPickedUp)
        let moreRice = try line(model, "rice")
        XCTAssertEqual(moreRice.toBuy, 300)
        XCTAssertEqual(model.shoppingPackPrice(for: moreRice),
                       ShoppingPackPrice(amountNeeded: 300, packs: 3, pricePerPackCents: 100, packQty: 100))
        XCTAssertEqual(model.pickup(for: moreRice), ShoppingPickup(inCart: 2, needed: 3))
        XCTAssertEqual(model.data.plan?.packPrices, entered, "entries are carried, not rewritten")
        XCTAssertEqual(model.listNotice, ["New: Chicken breast.", "White rice: now 3 packs. You have 2 in your cart."])

        let basket = try XCTUnwrap(model.currentBasket)
        let estimate = try XCTUnwrap(model.shoppingPackEstimate(for: basket))
        XCTAssertEqual(estimate.knownSubtotalCents, 279 + 300 + 250)
        XCTAssertEqual(estimate.missingPriceCount, basket.purchaseLines.count - 3)

        // Undo brings back exactly what was entered.
        model.undo()
        XCTAssertEqual(model.shoppingPackPrice(for: try line(model, "eggs")),
                       ShoppingPackPrice(amountNeeded: 10, packs: 1, pricePerPackCents: 279))
        XCTAssertEqual(model.shoppingPackPrice(for: try line(model, "rice")),
                       ShoppingPackPrice(amountNeeded: 150, packs: 2, pricePerPackCents: 100, packQty: 100))
        XCTAssertTrue(model.pickup(for: try line(model, "rice")).isPickedUp)
        XCTAssertTrue(model.listNotice.isEmpty)
    }

    func testAPriceWithoutASizeIsNotGuessedWhenMoreIsNeeded() throws {
        let model = AppModel(url: nil)
        let createdAt = try starterPlan(model)
        model.swap(dinner: 2, to: "chicken-rice-bowls")
        XCTAssertTrue(model.listNotice.isEmpty, "nothing picked up or priced yet")
        let four = try line(model, "tortillas")
        XCTAssertEqual(four.toBuy, 4)
        try model.saveShoppingPackPrice(for: four, planCreatedAt: createdAt, packsText: "1", priceText: "2.50")
        model.setPickedUp(four, true)

        model.undo()
        let eight = try line(model, "tortillas")
        XCTAssertEqual(eight.toBuy, 8)
        XCTAssertNil(model.shoppingPackPrice(for: eight))
        XCTAssertEqual(model.data.plan?.packPrices?["tortillas"]?.amountNeeded, 4, "the entry is still stored")
        // The pack in the cart is not forgotten, but it is not counted as enough either.
        let pickup = model.pickup(for: eight)
        XCTAssertEqual(pickup, ShoppingPickup(inCart: 0, needed: 1, unconfirmed: 1))
        XCTAssertFalse(pickup.isPickedUp)
        XCTAssertTrue(pickup.isPartial)
        XCTAssertEqual(pickup.note, "1 in your cart. Check you have enough.")
        XCTAssertEqual(model.listNotice,
                       ["Flour tortillas: you need more now, so enter the pack count again. You have 1 in your cart."])

        // Pricing it again for the larger amount counts that pack toward the new count.
        try model.saveShoppingPackPrice(for: eight, planCreatedAt: createdAt, packsText: "2", priceText: "2.50")
        XCTAssertEqual(model.pickup(for: eight), ShoppingPickup(inCart: 1, needed: 2))
        XCTAssertEqual(model.pickup(for: eight).note, "1 of 2 in your cart")
        model.setPickedUp(eight, true)
        XCTAssertTrue(model.pickup(for: eight).isPickedUp)
        model.setPickedUp(eight, false)
        XCTAssertEqual(model.pickup(for: eight), ShoppingPickup(inCart: 0, needed: 2))
    }

    func testAGroceryThatLeavesTheListStaysNamedUntilCleared() throws {
        let model = AppModel(url: nil)
        _ = try starterPlan(model)
        model.swap(dinner: 2, to: "chicken-rice-bowls")
        model.setPickedUp(try line(model, "chicken-breast"), true)
        XCTAssertTrue(model.cartLeftovers.isEmpty)

        // Back to wraps: chicken is no longer on the list but is still in the cart.
        model.undo()
        XCTAssertNil(model.currentBasket?.purchaseLines.first { $0.ingredientId == "chicken-breast" })
        XCTAssertEqual(model.cartLeftovers.map(\.name), ["Chicken breast"])
        XCTAssertEqual(model.listNotice, ["Chicken breast: no longer needed. It's still in your cart."])

        // A pantry amount that covers a picked-up grocery counts the same way.
        model.setPickedUp(try line(model, "rice"), true)
        model.setPantryText("rice", "150")
        XCTAssertEqual(model.cartLeftovers.map(\.name), ["Chicken breast", "White rice"])
        XCTAssertEqual(model.listNotice, ["Chicken breast: no longer needed. It's still in your cart.",
                                          "White rice: no longer needed. It's still in your cart."])

        // Clearing a row forgets its marks, so the grocery does not come back picked up.
        let chicken = try XCTUnwrap(model.cartLeftovers.first { $0.id == "chicken-breast" })
        model.removeCartLeftover(chicken)
        XCTAssertEqual(model.cartLeftovers.map(\.name), ["White rice"])
        model.setPantryText("rice", "")
        XCTAssertTrue(model.cartLeftovers.isEmpty)
        XCTAssertTrue(model.pickup(for: try line(model, "rice")).isPickedUp, "rice returns still picked up")
        model.swap(dinner: 2, to: "chicken-rice-bowls")
        XCTAssertFalse(model.pickup(for: try line(model, "chicken-breast")).isPickedUp)
    }

    func testSavedWeekRecordsCarriedMarksForTheListAsSaved() throws {
        let model = AppModel(url: nil)
        let createdAt = try starterPlan(model)
        let eggs = try line(model, "eggs")
        try model.saveShoppingPackPrice(for: eggs, planCreatedAt: createdAt, packsText: "1", priceText: "2.79")
        model.setPickedUp(eggs, true)
        model.setPickedUp(try line(model, "black-beans"), true)
        model.swap(dinner: 2, to: "chicken-rice-bowls")

        let saved = try model.saveWeek(named: "After a swap")
        let fewerEggs = try line(model, "eggs")
        let carried = try XCTUnwrap(model.shoppingPackPrice(for: fewerEggs))
        XCTAssertEqual(saved.packPrices, ["eggs": carried])
        // Eggs are recorded under the mark for the list as saved. Beans are one can short, so they are not.
        XCTAssertEqual(saved.checks, [shoppingCheckKey(fewerEggs, model.product("eggs"), packPrice: carried): true])
        XCTAssertEqual(try importBackup(model.exportBackup(), catalog: model.sample).weeks.first, saved)
    }

    func testEditingAPriceAfterASwapKeepsPickupOnlyForTheSameCount() throws {
        let model = AppModel(url: nil)
        let createdAt = try starterPlan(model)
        let eggs = try line(model, "eggs")
        try model.saveShoppingPackPrice(for: eggs, planCreatedAt: createdAt, packsText: "1", priceText: "2.79")
        model.setPickedUp(eggs, true)
        model.swap(dinner: 2, to: "chicken-rice-bowls")
        let fewer = try line(model, "eggs")

        // Same count at a new price: still picked up.
        try model.saveShoppingPackPrice(for: fewer, planCreatedAt: createdAt, packsText: "1", priceText: "2.99")
        XCTAssertTrue(model.pickup(for: fewer).isPickedUp)
        // A different count is a different purchase: the mark goes, including the one made before the swap.
        try model.saveShoppingPackPrice(for: fewer, planCreatedAt: createdAt, packsText: "2", priceText: "1.59")
        XCTAssertEqual(model.pickup(for: fewer), ShoppingPickup(inCart: 0, needed: 2))
        XCTAssertFalse(model.data.checks.keys.contains { $0.hasPrefix("list|eggs|") })
    }

    func testMarksForADifferentProductAreKeptButNotCountedAsEnough() throws {
        let model = AppModel(url: nil)
        _ = try starterPlan(model)
        let rice = try line(model, "rice")
        model.setPickedUp(rice, true)
        XCTAssertTrue(model.pickup(for: rice).isPickedUp)

        // A recorded price describes the shopper's own package. The sample-price mark is not counted
        // as that product, but the row still says a pack is in the cart.
        model.setPriceMode(.recorded)
        try model.savePrice("rice", packageText: "400", priceText: "3.17", seenOn: Date(), store: "Example grocer")
        let recorded = model.pickup(for: try line(model, "rice"))
        XCTAssertEqual(recorded, ShoppingPickup(inCart: 0, needed: 1, unconfirmed: 1))
        XCTAssertFalse(recorded.isPickedUp)
        XCTAssertEqual(recorded.note, "1 in your cart. Check you have enough.")
        // Confirming it, then unchecking, leaves nothing marked for rice.
        model.setPickedUp(try line(model, "rice"), true)
        XCTAssertTrue(model.pickup(for: try line(model, "rice")).isPickedUp)
        model.setPickedUp(try line(model, "rice"), false)
        XCTAssertEqual(model.pickup(for: try line(model, "rice")), ShoppingPickup(inCart: 0, needed: 1))
        XCTAssertTrue(cartMarks("rice", in: model.data.checks).isEmpty)

        // With no recorded package there is no pack count, so only a mark for exactly this amount counts.
        let eggs = try line(model, "eggs")
        XCTAssertEqual(model.pickup(for: eggs), ShoppingPickup(inCart: 0, needed: 1))
        model.setPickedUp(eggs, true)
        XCTAssertTrue(model.pickup(for: eggs).isPickedUp)
        model.setPickedUp(eggs, false)
        XCTAssertFalse(model.pickup(for: eggs).isPickedUp)
    }
}
