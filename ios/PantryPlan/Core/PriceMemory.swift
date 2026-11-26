import Foundation

/// Prices the household recorded for one pilot package, from a receipt or typed in, each with its
/// date. They are never example prices and never fill in a missing price on their own: the shopper
/// chooses to use them for a week's list.
struct RememberedPrice: Codable, Equatable {
    var cents: Int
    var recordedAt: Date
    var fromReceipt: Bool
    /// The price recorded before this one, to notice a rise.
    var previousCents: Int?
    var storeID: String?
    var packageQty: Int?
}

struct PriceMemory: Codable, Equatable {
    var prices: [String: RememberedPrice] = [:]

    static let storageKey = "kitchen.priceMemory.v1"
    static let pilotStoreID = "walmart-100"
    static let pilotStoreName = "Walmart #100"

    static func decode(_ data: Data) -> PriceMemory { (try? JSONDecoder().decode(PriceMemory.self, from: data)) ?? PriceMemory() }
    func encoded() -> Data { (try? JSONEncoder().encode(self)) ?? Data() }

    mutating func record(_ cents: [String: Int], at date: Date, fromReceipt: Bool,
                         storeID: String? = nil, packageSizes: [String: Int] = [:]) {
        for (id, value) in cents where value > 0 && value <= Limits.maxCents {
            let old = prices[id]
            let packageQty = packageSizes[id]
            let comparable = old.flatMap { $0.storeID == storeID && $0.packageQty == packageQty ? $0 : nil }
            let previous = comparable.map { $0.cents == value ? $0.previousCents : $0.cents } ?? nil
            prices[id] = RememberedPrice(cents: value, recordedAt: date, fromReceipt: fromReceipt,
                                         previousCents: previous, storeID: storeID, packageQty: packageQty)
        }
    }

    func matchedPrice(for line: BasketLine, storeID: String) -> RememberedPrice? {
        guard let price = prices[line.ingredientId], price.storeID == storeID,
              price.packageQty == line.packageQty, price.cents > 0, price.cents <= Limits.maxCents else { return nil }
        return price
    }

    func estimate(for lines: [BasketLine], storeID: String) -> RecordedPackageEstimate? {
        let matches = lines.compactMap { line in
            matchedPrice(for: line, storeID: storeID).map { ($0.cents * line.packages, $0.recordedAt) }
        }
        guard let oldestDate = matches.map(\.1).min() else { return nil }
        return RecordedPackageEstimate(cents: matches.reduce(0) { $0 + $1.0 },
                                       matchedLines: matches.count, totalLines: lines.count, oldestDate: oldestDate)
    }

    /// Groceries on this list whose latest recorded price is higher than the one before it.
    func rises(for lines: [BasketLine]) -> [(name: String, from: Int, to: Int)] {
        lines.compactMap { line in
            guard let price = prices[line.ingredientId], let before = price.previousCents, price.cents > before else { return nil }
            return (line.name, before, price.cents)
        }
    }
}

struct RecordedPackageEstimate: Equatable {
    let cents: Int
    let matchedLines: Int
    let totalLines: Int
    let oldestDate: Date

    var isComplete: Bool { matchedLines == totalLines }
}

/// One line of a receipt that ends in a price.
struct ReceiptLine: Equatable, Identifiable {
    var id: String { text }
    let text: String
    let cents: Int
}

/// Reads printed receipt lines into prices and suggests a line for each grocery. Every suggestion
/// is shown to the shopper to confirm or change; nothing is saved without them.
enum ReceiptParser {
    private static let skipWords = ["SUBTOTAL", "TOTAL", "TAX", "CHANGE", "CASH", "DEBIT", "CREDIT", "VISA", "MASTERCARD",
                                    "BALANCE", "SAVINGS", "COUPON", "DISCOUNT", "TEND", "PAYMENT", "REFUND", "AMOUNT DUE"]

    /// Receipt words for each pilot grocery, most specific first. Abbreviations follow common store receipts.
    static let keywords: [String: [String]] = [
        "green-onions": ["GREEN ONION", "GRN ONION", "SCALLION"],
        "chicken": ["CHICKEN", "CHKN", "CHIX", "BNLS"],
        "pepper": ["BELL PEP", "GREEN PEP", "PEPPER"],
        "onion": ["YELLOW ONION", "YEL ONION", "ONIONS", "ONION"],
        "tortillas": ["TORTILLA", "TORT"],
        "taco-seasoning": ["TACO SEAS", "TACO"],
        "salsa": ["SALSA"],
        "cheese": ["CHEESE", "CHS", "FIESTA"],
        "black-beans": ["BLACK BEAN", "BLK BEAN", "BLK BN"],
        "corn": ["CORN"],
        "eggs": ["EGGS", "EGG", "LG WHT"],
        "peas-carrots": ["PEAS", "CARROT"],
        "soy-sauce": ["SOY"],
        "ground-turkey": ["TURKEY", "GRND TRKY", "TRKY"],
        "penne": ["PENNE"],
        "marinara": ["MARINARA", "PASTA SAUCE", "SPAG SAUCE"],
        "sausage": ["SAUSAGE", "SMKD", "SMOKED"],
        "kidney-beans": ["KIDNEY", "KDNY"],
        "cajun-seasoning": ["CAJUN", "CHACHERE"],
        "rice": ["RICE"],
        "oil": ["VEG OIL", "VEGETABLE OIL", "CANOLA", "OIL"],
        "ground-beef": ["GROUND BEEF", "GRND BEEF", "GRD BEEF", "GRND CHUCK", "80/20", "BEEF"],
        "potatoes": ["RUSSET", "POTATO", "POTATOES"],
        "spaghetti": ["SPAGHETTI", "SPAGH"],
        "diced-tomatoes": ["DICED TOM", "DICED TOMATO", "TOMATOES"],
        "broccoli": ["BROCCOLI", "BROC"],
        "bacon": ["BACON"],
        "chicken-thighs": ["CHICKEN THIGH", "CHKN THIGH", "THIGH", "THGH"],
        "tilapia": ["TILAPIA"],
        "meatballs": ["MEATBALL", "MTBALL"],
        "tuna": ["TUNA"],
        "garlic": ["GARLIC"],
        "butter": ["BUTTER"],
        "sour-cream": ["SOUR CREAM", "SR CREAM"],
        "mozzarella": ["MOZZARELLA", "MOZZ"],
        "parmesan": ["PARMESAN", "PARM"],
        "chicken-broth": ["CHICKEN BROTH", "CHKN BROTH", "CHKN BRTH", "BROTH"],
        "elbows": ["ELBOW", "MACARONI"],
        "bbq-sauce": ["BBQ", "BARBECUE"],
        "teriyaki": ["TERIYAKI"],
        "refried-beans": ["REFRIED", "RFRD"],
        "cream-of-chicken": ["CREAM OF CHICKEN", "CRM CHKN", "CR CHICKEN"],
        "hamburger-buns": ["BUNS", "HAMBURGER"],
        "sweet-potatoes": ["SWEET POTATO", "SWT POT", "YAM"],
        "mixed-veg": ["MIXED VEG", "MXD VEG"],
        "green-beans": ["GREEN BEAN", "GRN BEAN", "CUT BEANS"],
    ]

    /// Lines that end in a price, skipping totals, tax and payment lines. A "2 AT 1 FOR 0.84" line
    /// gives the price of one item.
    static func lines(from text: [String]) -> [ReceiptLine] {
        var result: [ReceiptLine] = []
        var unpricedName: String?
        for raw in text {
            let line = raw.uppercased().trimmingCharacters(in: .whitespaces)
            guard !skipWords.contains(where: line.contains) else { unpricedName = nil; continue }
            if let each = firstMatch(#"\d+\s*@\s*1?\s*(?:FOR)?\s*\$?(\d{1,3}\.\d{2})"#, in: line)
                ?? firstMatch(#"\d+\s+AT\s+1\s+FOR\s+\$?(\d{1,3}\.\d{2})"#, in: line),
               let cents = cents(each) {
                // The per-item line follows the item's name line, which may or may not carry a price.
                if let name = unpricedName {
                    result.append(ReceiptLine(text: name, cents: cents))
                } else if let previous = result.popLast() {
                    result.append(ReceiptLine(text: previous.text, cents: cents))
                }
                unpricedName = nil
                continue
            }
            guard let price = firstMatch(#"\$?(\d{1,3}\.\d{2})\s*-?\s*[A-Z]{0,2}\s*$"#, in: line), let cents = cents(price) else {
                unpricedName = line.isEmpty ? nil : line
                continue
            }
            unpricedName = nil
            result.append(ReceiptLine(text: line, cents: cents))
        }
        return result
    }

    /// The receipt line that most likely names this grocery, or nil.
    static func suggestion(for ingredientId: String, in lines: [ReceiptLine]) -> ReceiptLine? {
        guard let words = keywords[ingredientId] else { return nil }
        let others = keywords.filter { $0.key != ingredientId }
        for word in words {
            for line in lines where line.text.contains(word) {
                // Skip a line that more specifically names another grocery ("GREEN ONION" is not "ONION").
                let better = others.contains { other in other.value.contains { $0.count > word.count && $0.contains(word) && line.text.contains($0) } }
                if !better { return line }
            }
        }
        return nil
    }

    private static func firstMatch(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              match.numberOfRanges > 1, let range = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[range])
    }

    private static func cents(_ text: String) -> Int? {
        let parts = text.split(separator: ".")
        guard parts.count == 2, let dollars = Int(parts[0]), let pennies = Int(parts[1]) else { return nil }
        let value = dollars * 100 + pennies
        return value > 0 ? value : nil
    }
}
