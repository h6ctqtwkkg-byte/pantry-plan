import Foundation

enum ShopWeekday: Int, Codable, CaseIterable, Identifiable {
    case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday

    var id: Self { self }
    var title: String { Calendar.current.weekdaySymbols[rawValue - 1] }
}

struct SundayFoodNote: Codable, Equatable {
    let text: String
    let match: FoodPreferenceMatch?
}

/// A pantry confirmation belongs to one week. Shopping never creates a confirmation.
struct SundayWeek: Codable, Equatable, Identifiable {
    var id = UUID()
    var people = 2 { didSet { if people != oldValue { pickup = nil } } }
    static let defaultDinnerCount = 5
    var dinners = SundayWeek.defaultDinnerCount
    var budgetCents = 4000
    var pantry: [String: Int] = [:] { didSet { if pantry != oldValue { pickup = nil } } }
    var suggestions: [String: Int] = [:]
    var excluded: Set<String> = []
    var favorites: Set<String> = []
    var slots: [String] = [] {
        didSet {
            guard slots != oldValue else { return }
            pickup = nil
            if let dinnerDays {
                let oldIDs = Set(oldValue)
                let newIDs = Set(slots)
                var updated = dinnerDays.filter { newIDs.contains($0.key) }
                if slots.count == oldValue.count {
                    for (previous, replacement) in zip(oldValue, slots)
                        where !newIDs.contains(previous) && !oldIDs.contains(replacement) {
                        updated[replacement] = dinnerDays[previous]
                    }
                }
                self.dinnerDays = updated.isEmpty ? nil : updated
            }
        }
    }
    /// Optional so existing weeks continue to open as an undated list.
    var dinnerDays: [String: ShopWeekday]?
    var pickup: WeekPickup?
    // Weeks saved before dinner selection already had a complete grocery list.
    var keptRecipeIDs: Set<String>?

    var keptSlots: [String] { slots.filter { keptRecipeIDs?.contains($0) ?? true } }

    func dinnerScheduled(on day: ShopWeekday) -> String? {
        slots.first { dinnerDays?[$0] == day }
    }

    func dinnerScheduled(onEnglishWeekday name: String) -> String? {
        guard let day = ShopWeekday.allCases.first(where: {
            String(describing: $0).caseInsensitiveCompare(name) == .orderedSame
        }) else { return nil }
        return dinnerScheduled(on: day)
    }

    mutating func setDinnerDay(_ day: ShopWeekday?, for id: String) throws {
        guard slots.contains(id), cooked?.contains(id) != true else {
            throw ValidationError("Choose a dinner you haven’t cooked yet.")
        }
        var updated = dinnerDays ?? [:]
        if let day, let other = dinnerScheduled(on: day), other != id {
            guard cooked?.contains(other) != true else {
                throw ValidationError("You already cooked a dinner for \(day.title).")
            }
            updated[other] = updated[id]
        }
        updated[id] = day
        dinnerDays = updated.isEmpty ? nil : updated
    }

    func groceryMenu() throws -> SundayMenu? {
        if let pickup { return try pickup.shoppingMenu(for: self) }
        guard !keptSlots.isEmpty else { return nil }
        return try SundayPilot.quote(slots: keptSlots, people: people, budgetCents: budgetCents, pantry: pantry)
    }

    mutating func toggleKeep(_ id: String) {
        guard slots.contains(id) else { return }
        var kept = Set(keptSlots)
        if kept.contains(id) { kept.remove(id) } else { kept.insert(id) }
        keptRecipeIDs = kept
    }

    mutating func applySwap(_ newSlots: [String]) {
        guard newSlots.count == slots.count else { return }
        let kept = Set(keptSlots)
        let swaps = Array(zip(slots, newSlots))
        keptRecipeIDs = Set(swaps.compactMap { kept.contains($0.0) ? $0.1 : nil })
        let days = dinnerDays
        slots = newSlots
        if let days {
            var transferred: [String: ShopWeekday] = [:]
            for (old, new) in swaps { transferred[new] = days[old] }
            dinnerDays = transferred.isEmpty ? nil : transferred
        }
    }
    /// Dinners marked cooked this week. Optional so weeks saved before it still open.
    var cooked: Set<String>?
    /// Nil means the household hasn't answered yet. An empty set means they're open to anything.
    var tastes: Set<DinnerTaste>?
    var shoppingDay: ShopWeekday?
    var foodNote: SundayFoodNote?
    /// When this week began. Optional so weeks saved before it still open.
    var startedAt: Date?
    /// Dinners to rotate away from: last week's, plus any just replaced with "Pick new dinners".
    var recentRecipes: [String]?
    /// Everyday things to buy that aren't for the dinners (milk, bread). No prices; never in the estimate.
    var extras: [ExtraItem]?
    /// True once the household has looked over the dinners and moved on to shopping.
    var dinnersConfirmed: Bool?
    var previousWeeks: [PreviousWeek]?

    struct ExtraItem: Codable, Equatable, Identifiable {
        var id = UUID()
        var name: String
        var checked = false

        static let maxCount = 40
        static func cleaned(_ text: String) -> String? {
            let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return name.isEmpty || name.count > 60 ? nil : name
        }
    }

    /// Adds one extra item, ignoring blanks, duplicates (any case) and anything past the limit.
    @discardableResult
    mutating func addExtra(_ text: String) -> Bool {
        guard let name = ExtraItem.cleaned(text) else { return false }
        var list = extras ?? []
        guard list.count < ExtraItem.maxCount,
              !list.contains(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame }) else { return false }
        list.append(ExtraItem(name: name))
        extras = list
        return true
    }

    var skippedRecipes: Set<String> {
        excluded.union(foodNote?.match?.excludedRecipeIds ?? [])
    }
    private var requestedRecipes: Set<String> {
        Set(foodNote?.match?.preferredRecipeIds ?? [])
    }

    func currentMenu() throws -> SundayMenu {
        try menuUsingReservedRecipes(pantry: pantry)
    }

    private func menuUsingReservedRecipes(pantry: [String: Int]) throws -> SundayMenu {
        let fullCatalog = SundayPilot.catalog
        let catalog = try pickup.map { pickup in
            Catalog(ingredients: fullCatalog.ingredients, recipes: try pickup.reserving(slots, catalog: fullCatalog))
        } ?? fullCatalog
        return try SundayPilot.quote(slots: slots, people: people, budgetCents: budgetCents, pantry: pantry, catalog: catalog)
    }

    mutating func generate(updating previous: SundayWeek? = nil) throws {
        if let previous, id == previous.id,
           people == previous.people, dinners == previous.dinners, budgetCents == previous.budgetCents,
           pantry == previous.pantry, skippedRecipes == previous.skippedRecipes, favorites == previous.favorites,
           requestedRecipes == previous.requestedRecipes,
           (tastes ?? []) == (previous.tastes ?? []),
           previous.slots.count == dinners, (try? previous.currentMenu()) != nil {
            slots = previous.slots
            return
        }
        let menu = try SundayPilot.plan(people: people, dinners: dinners, budgetCents: budgetCents,
                                        pantry: pantry, excluded: skippedRecipes, favorites: favorites, tastes: tastes ?? [],
                                        requested: requestedRecipes, recent: Set(recentRecipes ?? []))
        keptRecipeIDs = keptRecipeIDs?.intersection(menu.slots)
        slots = menu.slots
    }

    func nextWeek(after menu: SundayMenu?) -> SundayWeek {
        var next = SundayWeek()
        next.keptRecipeIDs = []
        next.people = people
        next.dinners = dinners
        next.budgetCents = budgetCents
        next.favorites = favorites
        next.excluded = excluded
        next.foodNote = foodNote
        next.tastes = tastes
        next.shoppingDay = shoppingDay
        next.recentRecipes = slots
        // Extras not bought this week are still needed next week.
        let unbought = (extras ?? []).filter { !$0.checked }.map { ExtraItem(name: $0.name) }
        next.extras = unbought.isEmpty ? nil : unbought
        if let pickup, let stock = try? pickup.stock(for: self),
           let basket = try? menuUsingReservedRecipes(pantry: stock).basket {
            var remaining = stock
            for line in basket.lines { remaining[line.id] = line.pantryRemaining }
            next.suggestions = remaining.filter { $0.value > 0 }
            return next
        }
        for line in menu?.basket.lines ?? [] {
            let possible = line.purchasedLeftover + line.pantryRemaining
            if possible > 0 { next.suggestions[line.ingredientId] = possible }
        }
        return next
    }
}

/// One set of matches and checkmarks for this exact week's package list.
struct SundayShoppingRecord: Codable, Equatable {
    var listKey: String
    var checked: Set<String> = []
    var preparedLink = ""
    var cartSubtotalCents: Int?
    var cartReportedAt: Date?
    var pricesUpdatedAt: Date?
    var matchedQuoteCents: [String: Int] = [:]

    func matchedSubtotal(for basket: Basket) -> Int? {
        var total = 0
        for line in basket.purchaseLines {
            guard let price = matchedQuoteCents[line.id] else { return nil }
            total += price * line.packages
        }
        return total
    }

    static func key(weekID: UUID, basket: Basket) -> String {
        let packages = basket.purchaseLines.map {
            "\($0.ingredientId):\($0.packageQty):\($0.packages)"
        }.sorted()
        return ([weekID.uuidString] + packages).joined(separator: "|")
    }

    /// The same packages can stay checked after a change to a different grocery. A quote, prepared
    /// link or cart total belongs to the original full list and never carries to a revised list.
    func matched(to key: String) -> SundayShoppingRecord {
        if key == listKey { return self }
        let old = listKey.split(separator: "|")
        let new = key.split(separator: "|")
        guard let week = old.first, week == new.first else { return SundayShoppingRecord(listKey: key) }
        let preserved = Set(old.dropFirst()).intersection(new.dropFirst()).compactMap {
            $0.split(separator: ":", maxSplits: 1).first.map(String.init)
        }
        return SundayShoppingRecord(listKey: key, checked: checked.intersection(preserved))
    }

    static func read(_ data: Data?, for key: String) -> SundayShoppingRecord {
        let saved = data.flatMap { try? JSONDecoder().decode(SundayShoppingRecord.self, from: $0) }
        return saved?.matched(to: key) ?? SundayShoppingRecord(listKey: key)
    }

    static func sharedListURL(_ raw: String) -> URL? {
        guard let parts = URLComponents(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)),
              parts.scheme?.lowercased() == "https",
              ["www.walmart.com", "walmart.com"].contains(parts.host?.lowercased() ?? ""),
              parts.user == nil, parts.password == nil, parts.port == nil else { return nil }
        let path = parts.percentEncodedPath.split(separator: "/")
        guard path.count == 4, path[0] == "lists", path[1] == "shared", path[2] == "WL",
              let id = UUID(uuidString: String(path[3])) else { return nil }
        return URL(string: "https://www.walmart.com/lists/shared/WL/\(id.uuidString.lowercased())")
    }
}

/// One Walmart.com item matched by hand to a Sunday pilot grocery, in the grocery's own unit.
struct WalmartItemMatch: Equatable {
    let itemID: String
    let name: String
    let packageQty: Int
}

/// A cart link for Walmart's add-to-cart page plus any groceries it could not include.
struct WalmartCartHandoff: Equatable {
    struct Item: Equatable {
        let ingredientId: String
        let match: WalmartItemMatch
        let quantity: Int
    }
    let url: URL
    let items: [Item]
    let unmatched: [BasketLine]
}

/// Sends a week's groceries to the shopper's own Walmart cart. Walmart's iPhone app claims
/// www.walmart.com/affil/cart/addToCart, so iOS can open the app instead of a browser.
/// Item IDs were matched by hand at walmart.com on Nov 18, 2026 (store #100 shown). They carry
/// no prices: Walmart sets the price, store and availability, and the shopper checks out there.
enum WalmartCart {
    static let matches: [String: WalmartItemMatch] = [
        "chicken": .init(itemID: "10414680", name: "Great Value Boneless Skinless Chicken Breasts, 3 lb (Frozen)", packageQty: 1361),
        "pepper": .init(itemID: "44390945", name: "Fresh Green Bell Pepper, each", packageQty: 1),
        "onion": .init(itemID: "10447842", name: "Fresh Yellow Onions, 3 lb bag", packageQty: 6),
        "tortillas": .init(itemID: "953466267", name: "Great Value Medium Soft Taco Flour Tortillas, 10 ct", packageQty: 10),
        "taco-seasoning": .init(itemID: "379517847", name: "Great Value Taco Seasoning Mix, 1 oz", packageQty: 28),
        "salsa": .init(itemID: "3562572626", name: "Great Value Thick and Chunky Salsa Medium, 16 oz", packageQty: 454),
        "cheese": .init(itemID: "10452562", name: "Great Value Fiesta Blend Finely Shredded Cheese, 8 oz", packageQty: 227),
        "black-beans": .init(itemID: "10534038", name: "Great Value Black Beans, 15 oz", packageQty: 425),
        "corn": .init(itemID: "659879040", name: "Great Value Whole Kernel Corn, 12 oz (Frozen)", packageQty: 340),
        "eggs": .init(itemID: "145051970", name: "Great Value Large White Eggs, 12 ct", packageQty: 12),
        "peas-carrots": .init(itemID: "994038828", name: "Great Value Peas & Carrots, 12 oz (Frozen)", packageQty: 340),
        "soy-sauce": .init(itemID: "10315653", name: "Great Value Naturally Brewed Soy Sauce, 15 fl oz", packageQty: 444),
        "green-onions": .init(itemID: "51259361", name: "Fresh Green Onions, 1 bunch", packageQty: 6),
        "ground-turkey": .init(itemID: "20088303071", name: "Marketside Fresh Ground Turkey 93/7, 1 lb", packageQty: 454),
        "penne": .init(itemID: "10534084", name: "Great Value Penne Pasta, 16 oz", packageQty: 454),
        "marinara": .init(itemID: "19758051", name: "Great Value Traditional Pasta Sauce, 24 oz", packageQty: 680),
        "sausage": .init(itemID: "20850545", name: "Eckrich Smoked Sausage Rope, 13 oz", packageQty: 369),
        "kidney-beans": .init(itemID: "10534045", name: "Great Value Dark Red Kidney Beans, 15.5 oz", packageQty: 1),
        "cajun-seasoning": .init(itemID: "31000887", name: "Tony Chachere's Cajun Seasoning, 8 oz", packageQty: 227),
        "rice": .init(itemID: "10315394", name: "Great Value Long Grain Enriched Rice, 2 lb", packageQty: 907),
        "oil": .init(itemID: "10451002", name: "Great Value Vegetable Oil, 48 fl oz", packageQty: 1419),
        // Added Nov 19, 2026 from walmart.com item pages (sizes from the listing titles).
        "ground-beef": .init(itemID: "15136791", name: "80% Lean / 20% Fat Ground Beef Chuck, 1 lb Roll", packageQty: 454),
        "potatoes": .init(itemID: "10447837", name: "Fresh Whole Russet Potatoes, 5 lb Bag", packageQty: 2268),
        "spaghetti": .init(itemID: "10534115", name: "Great Value Spaghetti, 16 oz Box", packageQty: 454),
        "diced-tomatoes": .init(itemID: "10450990", name: "Great Value Diced Tomatoes in Tomato Juice, 14.5 oz Can", packageQty: 1),
        "broccoli": .init(itemID: "735585383", name: "Great Value Frozen Broccoli Florets, 12 oz Steamable Bag", packageQty: 340),
        // Added Nov 19, 2026 (later) from walmart.com item listings (sizes from the listing titles).
        "bacon": .init(itemID: "10293911", name: "Great Value Sliced Hickory Smoked Bacon, 16 oz", packageQty: 454),
        "chicken-thighs": .init(itemID: "51259017", name: "Great Value Boneless Skinless Chicken Thighs, 3 lb (Frozen)", packageQty: 1361),
        "tilapia": .init(itemID: "51259015", name: "Great Value Frozen Tilapia Fillets, 2 lb Bag", packageQty: 907),
        "meatballs": .init(itemID: "14336389", name: "Great Value Fully Cooked Homestyle Meatballs, 32 oz (Frozen)", packageQty: 907),
        "tuna": .init(itemID: "11965048", name: "Great Value Chunk Light Tuna in Water, 5 oz", packageQty: 1),
        "garlic": .init(itemID: "44391100", name: "Garlic Bulb, Fresh Whole, Each", packageQty: 10),
        "butter": .init(itemID: "132893363", name: "Great Value Sweet Cream Salted Butter, 16 oz, 4 Sticks", packageQty: 454),
        "sour-cream": .init(itemID: "12335111", name: "Great Value Original Sour Cream, 16 oz Tub", packageQty: 454),
        "mozzarella": .init(itemID: "10452371", name: "Great Value Finely Shredded Mozzarella Cheese, 8 oz Bag", packageQty: 227),
        "parmesan": .init(itemID: "10315402", name: "Great Value Grated Parmesan Cheese, 8 oz Shaker", packageQty: 227),
        "chicken-broth": .init(itemID: "44391066", name: "Great Value Reduced Sodium Chicken Broth, 32 oz Carton", packageQty: 946),
        "elbows": .init(itemID: "10534107", name: "Great Value Elbows, 16 oz Box", packageQty: 454),
        "bbq-sauce": .init(itemID: "593927194", name: "Great Value Original Barbecue Sauce, 18 oz", packageQty: 510),
        "teriyaki": .init(itemID: "16940527", name: "Great Value Teriyaki Marinade, 12.25 fl oz", packageQty: 362),
        "refried-beans": .init(itemID: "10534037", name: "Great Value Traditional Refried Beans, 16 oz", packageQty: 1),
        "cream-of-chicken": .init(itemID: "10315223", name: "Great Value 98% Fat Free Cream of Chicken Condensed Soup, 10.5 oz", packageQty: 1),
        "hamburger-buns": .init(itemID: "10450104", name: "Great Value Hamburger Buns, 8 Count, 11 oz", packageQty: 8),
        "sweet-potatoes": .init(itemID: "132720824", name: "Sweet Potatoes, Whole Fresh, 3 lb Bag", packageQty: 1361),
        "mixed-veg": .init(itemID: "817042496", name: "Great Value Frozen Mixed Vegetables, 12 oz Steamable Bag", packageQty: 340),
        "green-beans": .init(itemID: "576704015", name: "Great Value Frozen Cut Green Beans, 12 oz Bag", packageQty: 340),
    ]

    /// Builds one link for every matched grocery. Quantities come from what the week still needs
    /// after food at home, rounded up to whole Walmart packages. Returns nil when nothing matches.
    static func handoff(for basket: Basket, matches: [String: WalmartItemMatch] = WalmartCart.matches) -> WalmartCartHandoff? {
        var items: [WalmartCartHandoff.Item] = []
        var unmatched: [BasketLine] = []
        for line in basket.purchaseLines where line.toBuy > 0 {
            guard let match = matches[line.ingredientId], match.packageQty > 0 else {
                unmatched.append(line)
                continue
            }
            let quantity = (line.toBuy + match.packageQty - 1) / match.packageQty
            items.append(.init(ingredientId: line.ingredientId, match: match, quantity: quantity))
        }
        guard let url = link(for: items) else { return nil }
        return WalmartCartHandoff(url: url, items: items, unmatched: unmatched)
    }

    /// Only what this week's earlier sends haven't already put in the cart. Nil when nothing is new.
    static func remaining(_ handoff: WalmartCartHandoff, after log: WalmartSendLog) -> WalmartCartHandoff? {
        let items = handoff.items.compactMap { item -> WalmartCartHandoff.Item? in
            let extra = item.quantity - log.sentQuantities[item.match.itemID, default: 0]
            return extra > 0 ? .init(ingredientId: item.ingredientId, match: item.match, quantity: extra) : nil
        }
        guard let url = link(for: items) else { return nil }
        return WalmartCartHandoff(url: url, items: items, unmatched: handoff.unmatched)
    }

    /// True when an earlier send put more of something in the cart than this list needs now,
    /// for example after a dinner was swapped out. Walmart's link can only add, never remove.
    static func hasExtras(_ handoff: WalmartCartHandoff, after log: WalmartSendLog) -> Bool {
        let now = Dictionary(handoff.items.map { ($0.match.itemID, $0.quantity) }, uniquingKeysWith: +)
        return log.sentQuantities.contains { $0.value > now[$0.key, default: 0] }
    }

    private static func link(for items: [WalmartCartHandoff.Item]) -> URL? {
        guard !items.isEmpty else { return nil }
        let list = items.map { "\($0.match.itemID)%7C\($0.quantity)" }.joined(separator: ",")
        return URL(string: "https://www.walmart.com/affil/cart/addToCart?items=\(list)")
    }
}

/// Everything Pantry Plan has sent to the Walmart cart for one week, added up across sends.
/// It belongs to the week, not to one list, so a swap after sending can't hide an earlier send.
struct WalmartSendLog: Codable, Equatable {
    var weekID: UUID
    var lastSentAt: Date
    var sentQuantities: [String: Int] = [:]

    static func recording(_ sent: WalmartCartHandoff, weekID: UUID, at date: Date, previous: WalmartSendLog?) -> WalmartSendLog {
        var log = (previous?.weekID == weekID ? previous : nil) ?? WalmartSendLog(weekID: weekID, lastSentAt: date)
        log.lastSentAt = date
        for item in sent.items { log.sentQuantities[item.match.itemID, default: 0] += item.quantity }
        return log
    }
}
