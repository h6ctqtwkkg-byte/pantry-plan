import SwiftUI
import UIKit
import PhotosUI

/// Shop mode: built for one hand in an aisle. Big rows grouped by store section, checked
/// packages drop to the bottom, and the sample estimate stays apart from the actual Walmart total.
struct ShopScreen: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .largeTitle) private var countSize: CGFloat = 64
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let week: SundayWeek
    let openCook: () -> Void
    let save: (SundayWeek) -> Void
    @AppStorage("kitchen.shopRoute") private var route = "store"
    @AppStorage("sundayPilot.shopping.v1") private var stored = Data()
    @AppStorage("sundayPilot.walmartSends.v1") private var sendsData = Data()
    @AppStorage("kitchen.rhythm.v1") private var rhythmData = Data()
    @State private var cartProblem: WalmartCartHandoff?
    @State private var confirmResend = false
    @State private var sending = false
    @State private var showPrices = KitchenLaunch.value("ppSheet") == "prices"
    @State private var liveCount = ShoppingLiveActivity.isRunning
    @State private var liveProblem = false

    @State private var confirmGroceries = KitchenLaunch.value("ppSheet") == "pickup"
    private var nextDinnerID: String? { week.slots.first { week.cooked?.contains($0) != true } }

    private var menu: SundayMenu? { try? week.groceryMenu() }

    var body: some View {
        ScrollView {
            if let menu {
                content(menu)
            } else {
                ContentUnavailableView("No dinners yet", systemImage: "basket",
                                       description: Text("Generate dinners in Plan to see what to buy."))
                    .padding(.top, 80)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.canvas.ignoresSafeArea())
        .sheet(isPresented: $showPrices) {
            if let menu {
                PricesSheet(menu: menu, weekID: week.id, budgetCents: week.budgetCents)
                    .presentedTint()
            }
        }
        .sheet(isPresented: $confirmGroceries) {
            if let nextDinnerID {
                AfterShoppingSheet(week: week, target: nextDinnerID, save: save) { _ in openCook() }
            }
        }
        .task {
            #if DEBUG
            if let r = KitchenLaunch.value("ppRoute") { route = r }
            if KitchenLaunch.value("ppExtras") == "1", week.extras == nil {
                var updated = week
                updated.addExtra("Milk"); updated.addExtra("Bread"); updated.addExtra("Bananas")
                updated.extras?[1].checked = true
                save(updated)
            }
            if let n = KitchenLaunch.value("ppCheck").flatMap(Int.init), let menu {
                update(menu) { $0.checked = Set(menu.basket.purchaseLines.prefix(n).map(\.id)) }
            }
            // Test hooks call the same send path the button calls. With ppFakeWalmart=1 nothing leaves the device.
            if let menu, let handoff = WalmartCart.handoff(for: menu.basket) {
                switch KitchenLaunch.value("ppAction") {
                case "send": sendToWalmart(handoff)
                case "send-twice":
                    sendToWalmart(handoff)
                    try? await Task.sleep(for: .seconds(1))
                    if sendLog != nil { confirmResend = true }
                default: break
                }
            }
            #endif
        }
    }

    @ViewBuilder private func content(_ menu: SundayMenu) -> some View {
        let record = record(for: menu)
        let lines = menu.basket.purchaseLines
        let total = lines.reduce(0) { $0 + $1.packages }
        let done = lines.filter { record.checked.contains($0.id) }.reduce(0) { $0 + $1.packages }
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 10) {
                // Step 2 of the week, named like the mode bar.
                Kicker("Step 2 of 3 · Shop" + (week.shoppingDay.map { " · \($0.title)" } ?? ""), color: .ink)
                if week.pickup != nil {
                    Text("Original shopping list · your dinners may have changed since pickup.")
                        .font(.subheadline).foregroundStyle(Color.inkSecondary)
                }
                routePicker
            }
            if lines.isEmpty {
                Label("Food at home covers every dinner. Nothing to buy.", systemImage: "checkmark.circle")
                    .font(.headline)
                ExtrasSection(week: week, save: save)
            } else if route == "walmart" {
                walmartRoute(menu, record: record, lines: lines)
            } else {
                storeRoute(menu, record: record, lines: lines, total: total, done: done)
            }
            if nextDinnerID != nil {
                Button { confirmGroceries = true } label: {
                    Label(week.pickup == nil ? "Confirm what came home" : "Review groceries received", systemImage: "basket")
                }
                .buttonStyle(ChipStyle())
            }
            Button(action: openCook) {
                HStack(spacing: 14) {
                    Image(systemName: "frying.pan").font(.title2).foregroundStyle(Color.action).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Next: start cooking").font(.system(.headline, design: .rounded, weight: .bold)).foregroundStyle(Color.ink)
                        Text("One step at a time, in big letters").font(.subheadline).foregroundStyle(Color.inkSecondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "arrow.right").font(.headline).foregroundStyle(Color.action).accessibilityHidden(true)
                }
                .padding(16)
                .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.ink, lineWidth: 2))
                .contentShape(RoundedRectangle(cornerRadius: 22))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18).padding(.top, 8).padding(.bottom, 28)
    }

    /// The cart count on the Lock Screen while shopping, only when the shopper asks for it.
    @ViewBuilder private var lockScreenCount: some View {
        Button {
            if liveCount {
                ShoppingLiveActivity.stop()
                liveCount = false
            } else {
                do {
                    try ShoppingLiveActivity.start(PantrySnapshotBuilder.make(week: week, recordData: stored))
                    liveCount = ShoppingLiveActivity.isRunning
                    liveProblem = !liveCount
                } catch { liveProblem = true }
            }
        } label: {
            Label(liveCount ? "Stop the Lock Screen count" : "Show the cart count on the Lock Screen",
                  systemImage: liveCount ? "lock.slash" : "lock.iphone")
        }
        .buttonStyle(ChipStyle())
        if liveProblem {
            WarningText(text: "Live Activities are off for Easy Dinners. Turn them on in Settings > Easy Dinners.")
        }
    }

    /// Two plain choices instead of one screen that does both.
    private var routePicker: some View {
        let stacked = typeSize >= .xxLarge
        let layout = stacked
            ? AnyLayout(VStackLayout(spacing: 6))
            : AnyLayout(HStackLayout(spacing: 6))
        let background = stacked
            ? AnyShape(RoundedRectangle(cornerRadius: 20))
            : AnyShape(Capsule())
        return layout {
            routeButton("store", title: "In the store", symbol: "cart")
            routeButton("walmart", title: "Order on Walmart", symbol: "iphone")
        }
        .padding(6)
        .background(Color.surface, in: background)
    }

    private func routeButton(_ id: String, title: String, symbol: String) -> some View {
        let selected = route == id
        let stacked = typeSize >= .xxLarge
        let shape = stacked ? AnyShape(RoundedRectangle(cornerRadius: 16)) : AnyShape(Capsule())
        return Button { withAnimation(reduceMotion ? nil : .snappy) { route = id } } label: {
            Group {
                if typeSize.isAccessibilitySize { Text(title) }
                else { Label(title, systemImage: symbol) }
            }
            .font(.subheadline.weight(.bold))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, stacked ? 12 : 0)
            .padding(.vertical, stacked ? 8 : 0)
            .frame(maxWidth: .infinity, minHeight: 48, alignment: stacked ? .leading : .center)
            .foregroundStyle(selected ? Color.onAction : Color.ink)
            .background(selected ? Color.actionFill : Color.clear, in: shape)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
    }

    @ViewBuilder private func storeRoute(_ menu: SundayMenu, record: SundayShoppingRecord, lines: [BasketLine], total: Int, done: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Group {
                if typeSize.isAccessibilitySize {
                    Text("\(done) of \(total) in your cart")
                        .font(.system(.headline, design: .rounded, weight: .bold))
                        .foregroundStyle(Color.ink)
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(done)").font(.system(size: min(countSize, 88), weight: .black, design: .rounded))
                            .monospacedDigit().foregroundStyle(Color.ink)
                            .contentTransition(.numericText(value: Double(done)))
                        Text("of \(total) in your cart")
                            .font(.system(.title3, design: .rounded, weight: .bold)).foregroundStyle(Color.inkSecondary)
                    }
                }
            }
            .animation(reduceMotion ? nil : .snappy(duration: 0.35), value: done)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(done) of \(total) items in your cart")
            .task(id: done == total) { if total > 0 && done == total { markShopped() } }
            MeterBar(fraction: total == 0 ? 1 : Double(done) / Double(total))
                // The count and meter roll as items go in the cart; instant with Reduce Motion.
                .animation(reduceMotion ? nil : .snappy(duration: 0.35), value: done)
            Text("Estimated \(menu.basket.totals.subtotalCents.map(formatCents) ?? "cost incomplete") (example prices)")
                .font(.subheadline).foregroundStyle(Color.inkSecondary)
        }
        if done == total {
            // Closes the "did I get everything?" loop in plain words.
            Label("Everything’s in your cart. Next: cook.", systemImage: "checkmark.circle.fill")
                .font(.system(.headline, design: .rounded, weight: .bold)).foregroundStyle(Color.ink)
        } else {
            Text("Tap an item when it’s in your cart.").font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink)
        }
        ForEach(StoreAisle.allCases) { aisle in
            let open = lines.filter { StoreAisle.of($0.id) == aisle && !record.checked.contains($0.id) }
            if !open.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Kicker(aisle.title, color: .ink)
                    VStack(spacing: 0) {
                        ForEach(open) { line in
                            shopRow(line, checked: false, menu: menu)
                            if line.id != open.last?.id { Divider().padding(.leading, 76) }
                        }
                    }
                    .background(Color.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            }
        }
        ExtrasSection(week: week, save: save)
        let inCart = lines.filter { record.checked.contains($0.id) }
        if !inCart.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Kicker("In your cart")
                VStack(spacing: 0) {
                    ForEach(inCart) { line in shopRow(line, checked: true, menu: menu) }
                }
            }
        }
        shoppingDetails(menu)
        ShareLink(item: shareText(menu, record: record)) {
            Label("Share list", systemImage: "square.and.arrow.up")
        }
        .buttonStyle(ChipStyle())
        lockScreenCount
        HouseholdListPanel(snapshot: PantrySnapshotBuilder.make(week: week, recordData: stored))
    }

    /// Whole packages leave some food over. Naming what won't keep helps plan a use for it.
    @ViewBuilder private func leftoverNote(_ menu: SundayMenu) -> some View {
        let left = LessWaste.leftovers(menu.basket)
        if week.pickup == nil && !left.isEmpty {
            // A short list reads faster than a sentence: one leftover per line.
            VStack(alignment: .leading, spacing: 4) {
                Label("Left over, won’t keep long", systemImage: "leaf")
                    .font(.subheadline.weight(.bold)).foregroundStyle(Color.ink)
                ForEach(left, id: \.ingredientId) { item in
                    Text("• " + item.text.prefix(1).uppercased() + item.text.dropFirst())
                        .font(.subheadline).foregroundStyle(Color.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("Save what you can safely keep for another dinner.")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
            }
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder private func shoppingDetails(_ menu: SundayMenu) -> some View {
        let fromHome = menu.basket.lines.filter { $0.pantryUsed > 0 }
        let combined = week.pickup == nil ? (try? SundayPilot.sharedPackagesSaved(slots: menu.slots, people: week.people)) ?? 0 : 0
        if combined > 0 || !fromHome.isEmpty || !LessWaste.leftovers(menu.basket).isEmpty {
            DisclosureGroup("How the list was calculated") {
                if !fromHome.isEmpty {
                    Label("From home: " + fromHome.map { $0.name.lowercased() }.formatted(.list(type: .and)), systemImage: "house")
                        .font(.subheadline).foregroundStyle(Color.inkSecondary)
                        .padding(.bottom, 6)
                }
                if combined > 0 {
                    Text("Combining these dinners saves \(combined) \(combined == 1 ? "package" : "packages") before using food at home.")
                        .font(.subheadline).foregroundStyle(Color.inkSecondary)
                        .padding(.bottom, 6)
                }
                leftoverNote(menu)
            }
            .frame(minHeight: 44)
        }
    }

    @ViewBuilder private func walmartRoute(_ menu: SundayMenu, record: SundayShoppingRecord, lines: [BasketLine]) -> some View {
        costPair(menu, record: record)
        if let handoff = WalmartCart.handoff(for: menu.basket) { walmartPanel(handoff) }
        if let extras = week.extras?.filter({ !$0.checked }), !extras.isEmpty {
            Label("Add these yourself in Walmart: " + extras.map(\.name).joined(separator: ", "), systemImage: "plus.circle")
                .font(.footnote.weight(.semibold)).foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        VStack(alignment: .leading, spacing: 8) {
            Kicker("What gets added", color: .ink)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(lines) { line in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(line.packages)×").font(.system(.body, design: .rounded, weight: .black)).monospacedDigit()
                            .frame(minWidth: 32, alignment: .leading)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(line.name).font(.body.weight(.semibold)).foregroundStyle(Color.ink)
                            Text(line.packageLabel).font(.footnote).foregroundStyle(Color.inkSecondary)
                        }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.vertical, 6)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        shoppingDetails(menu)
        Button { showPrices = true } label: {
            Label("Pickup, prices and your Walmart total", systemImage: "tag").frame(minHeight: 44, alignment: .leading)
        }
        .font(.body.weight(.semibold))
    }

    private func shopRow(_ line: BasketLine, checked: Bool, menu: SundayMenu) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(reduceMotion ? nil : .snappy) {
                update(menu) {
                    if $0.checked.contains(line.id) { $0.checked.remove(line.id) } else { $0.checked.insert(line.id) }
                }
            }
        } label: {
            HStack(spacing: 14) {
                if !typeSize.isAccessibilitySize {
                    Text("\(line.packages)×")
                        .font(.system(.title3, design: .rounded, weight: .black)).monospacedDigit()
                        .foregroundStyle(checked ? Color.inkSecondary : Color.ink)
                        .frame(minWidth: 48, minHeight: 48)
                        .background(checked ? Color.clear : Color.canvas, in: Circle())
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(line.name).font(.system(.title3, weight: .semibold))
                        .strikethrough(checked).foregroundStyle(checked ? Color.inkSecondary : Color.ink)
                    Text(typeSize.isAccessibilitySize ? "\(line.packages) × \(line.packageLabel)" : line.packageLabel)
                        .font(.subheadline).foregroundStyle(Color.inkSecondary)
                }
                Spacer(minLength: 8)
                Image(systemName: checked ? "checkmark.circle.fill" : "circle")
                    .font(.title).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(checked ? Color.action : Color.inputEdge)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 68, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(line.name), \(line.packages) × \(line.packageLabel)")
        .accessibilityValue(checked ? "In cart" : "Not yet")
        .accessibilityHint(checked ? "Moves it back to the list" : "Marks it in your cart")
    }

    /// The two numbers are never blended: one is invented, one comes from the shopper's own cart.
    private func costPair(_ menu: SundayMenu, record: SundayShoppingRecord) -> some View {
        let actual: (String, String)? = {
            if let cents = record.cartSubtotalCents { return (formatCents(cents), "Your Walmart cart") }
            if let cents = record.matchedSubtotal(for: menu.basket) { return (formatCents(cents), "Shelf prices you matched") }
            return nil
        }()
        return Group {
            if typeSize.isAccessibilitySize {
                // At the largest sizes, one compact row keeps the aisle list near the top.
                Button { showPrices = true } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Estimated \(menu.basket.totals.subtotalCents.map(formatCents) ?? "incomplete") (example prices)")
                            .foregroundStyle(Color.ink)
                        Text("Your Walmart total: \(actual?.0 ?? "not entered")").foregroundStyle(Color.action)
                    }
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens pickup and price entry")
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 10) { costBox(menu, actual: actual) }
                    VStack(alignment: .leading, spacing: 10) { costBox(menu, actual: actual) }
                }
            }
        }
    }

    @ViewBuilder private func costBox(_ menu: SundayMenu, actual: (String, String)?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Kicker("Estimated")
            Text(menu.basket.totals.subtotalCents.map(formatCents) ?? "Incomplete")
                .font(.numeral(.title)).monospacedDigit().foregroundStyle(Color.ink)
            Text("Example prices").font(.footnote).foregroundStyle(Color.inkSecondary)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
        Button { showPrices = true } label: {
            VStack(alignment: .leading, spacing: 4) {
                Kicker("Your Walmart total", color: .action)
                Text(actual?.0 ?? "Not entered")
                    .font(actual == nil ? .system(.title3, design: .rounded, weight: .bold) : .numeral(.title))
                    .monospacedDigit().foregroundStyle(Color.ink)
                Text(actual?.1 ?? "Add your Walmart subtotal").font(.footnote).foregroundStyle(Color.inkSecondary)
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.action, lineWidth: 2))
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens pickup and price entry")
    }

    @ViewBuilder private func walmartPanel(_ handoff: WalmartCartHandoff) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                if sendLog == nil { sendToWalmart(handoff) } else { confirmResend = true }
            } label: {
                Label(sendLog == nil ? "Add \(groceryCount(handoff)) items to my Walmart cart" : "Add to Walmart cart again…", systemImage: "cart.badge.plus")
            }
            .buttonStyle(KitchenPrimaryStyle())
            .disabled(sending)
            .accessibilityHint("Opens the Walmart app with these packages added to your existing cart")
            .confirmationDialog("You already sent groceries this week", isPresented: $confirmResend, titleVisibility: .visible) {
                if let log = sendLog, let new = WalmartCart.remaining(handoff, after: log) {
                    Button("Send only what's new (\(groceryCount(new)))") { sendToWalmart(new) }
                }
                Button("Send the whole list again") { sendToWalmart(handoff) }
            } message: {
                Text(resendMessage(handoff))
            }
            if let log = sendLog {
                Label("Added to your Walmart cart \(log.lastSentAt.formatted(date: .abbreviated, time: .shortened)). Check the cart in Walmart before you check out.",
                      systemImage: "checkmark.circle")
                    .font(.footnote.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                if WalmartCart.hasExtras(handoff, after: log) {
                    WarningText(text: "Your Walmart cart still has groceries this list no longer needs. Remove them in Walmart.")
                }
            } else if !typeSize.isAccessibilitySize {
                Text("Opens the Walmart app and adds these to your cart. You check out in Walmart, where the real prices show.")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
            }
            if !handoff.unmatched.isEmpty {
                WarningText(text: "Add these yourself: \(handoff.unmatched.map(\.name).joined(separator: ", ")).")
            }
            if let problem = cartProblem {
                WarningText(text: "The Walmart app didn’t open, so nothing was added. Install it, or use your browser signed in to Walmart. Signed out, the groceries go to a guest cart.")
                Button("Open in browser instead") {
                    UIApplication.shared.open(problem.url) { opened in
                        if opened { recordSend(problem); cartProblem = nil }
                    }
                }
                .frame(minHeight: 44)
            }
        }
    }

    // MARK: Records

    private func record(for menu: SundayMenu) -> SundayShoppingRecord {
        let key = SundayShoppingRecord.key(weekID: week.id, basket: menu.basket)
        return SundayShoppingRecord.read(stored, for: key)
    }

    private func update(_ menu: SundayMenu, _ change: (inout SundayShoppingRecord) -> Void) {
        var updated = record(for: menu)
        change(&updated)
        if let encoded = try? JSONEncoder().encode(updated) { stored = encoded }
    }

    private func shareText(_ menu: SundayMenu, record: SundayShoppingRecord) -> String {
        let basket = menu.basket
        let products = Dictionary(uniqueKeysWithValues: SundayPilot.catalog.ingredients.map { ($0.id, $0.product) })
        let checkedKeys = Set(basket.purchaseLines.filter { record.checked.contains($0.id) }.compactMap { line in
            products[line.id].map { shoppingCheckKey(line, $0, packPrice: nil) }
        })
        let list = shoppingListText(basket, mode: .demo, productOf: { products[$0]! }, checked: checkedKeys.contains)
        let extras = (week.extras ?? []).map { "[\($0.checked ? "x" : " ")] \($0.name)" }
        let schedule = (extras.isEmpty ? "" : "\n\nAlso buy\n" + extras.joined(separator: "\n"))
            + (week.shoppingDay.map { "\nShop on \($0.title)" } ?? "")
        return list + schedule + "\n\nDinners\n" + week.slots.compactMap { id in SundayPilot.catalog.recipes.first { $0.id == id }?.name }.joined(separator: "\n")
    }

    /// This week's earlier sends, if any. A new week starts with none.
    private var sendLog: WalmartSendLog? {
        guard let log = try? JSONDecoder().decode(WalmartSendLog.self, from: sendsData), log.weekID == week.id else { return nil }
        return log
    }

    private func groceryCount(_ handoff: WalmartCartHandoff) -> Int {
        handoff.items.reduce(0) { $0 + $1.quantity }
    }

    private func resendMessage(_ handoff: WalmartCartHandoff) -> String {
        guard let log = sendLog else { return "" }
        let date = log.lastSentAt.formatted(date: .abbreviated, time: .shortened)
        var message: String
        if let new = WalmartCart.remaining(handoff, after: log) {
            message = "\(groceryCount(new)) packages on this list weren’t in your earlier send. Sending the whole list again adds another set of everything."
        } else {
            message = "Everything on this list went to your Walmart cart \(date). Sending it again adds another set."
        }
        if WalmartCart.hasExtras(handoff, after: log) {
            message += " Groceries for dinners you changed are still in your Walmart cart. Remove them there."
        }
        return message
    }

    /// Opens only the Walmart app (a universal link). If iOS can't hand the link to the app,
    /// nothing is added and the shopper chooses whether to use a browser instead.
    private func sendToWalmart(_ handoff: WalmartCartHandoff) {
        guard !sending else { return }
        #if DEBUG
        // Test runs record a send without contacting any retailer.
        if KitchenLaunch.value("ppFakeWalmart") == "1" { recordSend(handoff); cartProblem = nil; return }
        #endif
        sending = true
        UIApplication.shared.open(handoff.url, options: [.universalLinksOnly: true]) { opened in
            sending = false
            if opened {
                recordSend(handoff)
                cartProblem = nil
            } else {
                cartProblem = handoff
            }
        }
    }

    private func recordSend(_ handoff: WalmartCartHandoff) {
        let log = WalmartSendLog.recording(handoff, weekID: week.id, at: Date(), previous: sendLog)
        if let encoded = try? JSONEncoder().encode(log) { sendsData = encoded }
        markShopped()
    }

    /// Counts this week as shopped from the list, on this phone only.
    private func markShopped() {
        var rhythm = KitchenRhythm.decode(rhythmData)
        guard rhythm.shoppedWeeks?.contains(week.id) != true else { return }
        rhythm.markShopped(week.id)
        rhythmData = rhythm.encoded()
    }
}

/// Store tools kept out of the aisle: the pickup store, a prepared list, single-item search,
/// matched shelf prices and the actual cart subtotal.
private struct PricesSheet: View {
    let menu: SundayMenu
    let weekID: UUID
    let budgetCents: Int
    @AppStorage("sundayPilot.shopping.v1") private var stored = Data()
    @AppStorage(PriceMemory.storageKey) private var memoryData = Data()
    @State private var receiptPhoto: PhotosPickerItem?
    @State private var reading = false
    @State private var receipt: ReceiptScan?
    @State private var linkText = ""
    @State private var priceText = ""
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    private var record: SundayShoppingRecord {
        let key = SundayShoppingRecord.key(weekID: weekID, basket: menu.basket)
        return SundayShoppingRecord.read(stored, for: key)
    }

    private func update(_ change: (inout SundayShoppingRecord) -> Void) {
        var updated = record
        change(&updated)
        if let encoded = try? JSONEncoder().encode(updated) { stored = encoded }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let cents = record.cartSubtotalCents {
                        Text("Actual: \(formatCents(cents)) · \(budgetComparison(cents))").font(.headline)
                        if let time = record.cartReportedAt {
                            Text("From your cart, \(time.formatted(date: .abbreviated, time: .shortened))").font(.footnote)
                        }
                        Button("Clear actual subtotal") {
                            update { $0.cartSubtotalCents = nil; $0.cartReportedAt = nil }
                            priceText = ""
                        }
                    }
                    TextField("Dinner subtotal in dollars", text: $priceText).keyboardType(.decimalPad)
                    Button("Save actual subtotal") {
                        do {
                            let price = try parseMoneyToCents(priceText, field: "Dinner subtotal")
                            update { $0.cartSubtotalCents = price; $0.cartReportedAt = Date() }
                            error = nil
                            dismissKeyboard()
                        } catch { self.error = error.localizedDescription }
                    }
                    if let error { Text(error).font(.footnote).foregroundStyle(Color.danger) }
                } header: { Text("Actual Walmart total") } footer: {
                    Text("After checking every dinner package in your cart, enter only those packages, before tax and fees. Leave it blank if anything is missing.")
                }
                Section {
                    NavigationLink("Enter matched shelf prices") {
                        SundayPriceReview(lines: menu.basket.purchaseLines, initial: record.matchedQuoteCents,
                                          memory: PriceMemory.decode(memoryData)) { prices in
                            update { $0.matchedQuoteCents = prices; $0.pricesUpdatedAt = Date() }
                            remember(prices, fromReceipt: false, matchesPilotStore: true)
                        }
                    }
                    PhotosPicker(selection: $receiptPhoto, matching: .images) {
                        Label(reading ? "Reading the receipt…" : "Read prices from a receipt photo", systemImage: "doc.text.viewfinder")
                            .frame(minHeight: 44, alignment: .leading)
                    }
                    .disabled(reading)
                    ForEach(PriceMemory.decode(memoryData).rises(for: menu.basket.purchaseLines), id: \.name) { rise in
                        Label("\(rise.name) went up since you last recorded it: \(formatCents(rise.from)) to \(formatCents(rise.to))",
                              systemImage: "arrow.up.right")
                            .font(.footnote.weight(.semibold)).foregroundStyle(Color.ink)
                    }
                    let prices = record.matchedQuoteCents
                    if let total = record.matchedSubtotal(for: menu.basket) {
                        Text("Matched estimate \(formatCents(total)) · \(budgetComparison(total))")
                    } else if !prices.isEmpty {
                        Text("\(prices.count) of \(menu.basket.purchaseLines.count) matched. Budget fit is unknown.")
                    }
                    if !prices.isEmpty, let time = record.pricesUpdatedAt {
                        Text("Prices last edited \(time.formatted(date: .abbreviated, time: .shortened))").font(.footnote)
                    }
                } header: { Text("Before adding to cart") } footer: {
                    Text("Prices you record stay on this phone with their date. They’re never mixed into the example estimate.")
                }
                Section("Bentonville pickup") {
                    Link("Walmart #100 · 406 S Walton Blvd", destination: URL(string: "https://www.walmart.com/store/100-bentonville-ar")!)
                    DisclosureGroup("Have a prepared Walmart list?") {
                        TextField("Paste Walmart shared-list URL", text: $linkText)
                            .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
                        if let url = SundayShoppingRecord.sharedListURL(linkText) {
                            Link("Review prepared list in Walmart", destination: url)
                        } else if !linkText.isEmpty {
                            Text("Paste the full walmart.com/lists/shared/WL/ link.").font(.footnote).foregroundStyle(Color.caution)
                        }
                    }
                }
                Section("Find one package at a time") {
                    ForEach(menu.basket.purchaseLines) { line in
                        if let url = walmartSearchURL(for: line.productName + " " + line.packageLabel.components(separatedBy: " (")[0]) {
                            Link(destination: url) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(line.name).foregroundStyle(Color.ink)
                                    Text("\(line.packages) × \(line.packageLabel)").font(.subheadline).foregroundStyle(Color.inkSecondary)
                                }
                            }
                        }
                    }
                }
            }
            .screenBackground()
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Pickup and prices").navigationBarTitleDisplayMode(.inline)
            .navigationDestination(item: $receipt) { scan in
                ReceiptPriceReview(lines: menu.basket.purchaseLines, receipt: scan.lines) { prices, matchesPilotStore in
                    if matchesPilotStore && !prices.isEmpty {
                        update {
                            $0.matchedQuoteCents.merge(prices) { _, new in new }
                            $0.pricesUpdatedAt = Date()
                        }
                    }
                    remember(prices, fromReceipt: true, matchesPilotStore: matchesPilotStore)
                }
            }
            .onChange(of: receiptPhoto) { _, item in
                guard let item else { return }
                reading = true
                Task { @MainActor in
                    let data = try? await item.loadTransferable(type: Data.self)
                    var text: [String] = []
                    if let data { text = await ReceiptReader.lines(from: data) }
                    reading = false
                    receiptPhoto = nil
                    receipt = ReceiptScan(lines: ReceiptParser.lines(from: text))
                }
            }
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .onAppear {
                linkText = record.preparedLink
                if let cents = record.cartSubtotalCents { priceText = formatCents(cents) }
            }
            .onChange(of: linkText) { _, text in
                let canonical = SundayShoppingRecord.sharedListURL(text)?.absoluteString ?? ""
                if canonical != record.preparedLink { update { $0.preparedLink = canonical } }
            }
        }
    }

    private func remember(_ prices: [String: Int], fromReceipt: Bool, matchesPilotStore: Bool) {
        var memory = PriceMemory.decode(memoryData)
        let sizes = Dictionary(uniqueKeysWithValues: menu.basket.purchaseLines.map { ($0.ingredientId, $0.packageQty) })
        memory.record(prices, at: Date(), fromReceipt: fromReceipt,
                      storeID: matchesPilotStore ? PriceMemory.pilotStoreID : nil,
                      packageSizes: matchesPilotStore ? sizes : [:])
        memoryData = memory.encoded()
    }

    private func budgetComparison(_ total: Int) -> String {
        let delta = budgetCents - total
        if delta == 0 { return "right at your budget" }
        return "\(formatCents(abs(delta))) \(delta > 0 ? "under" : "over") budget"
    }
}

private struct ReceiptScan: Identifiable, Hashable {
    let id = UUID()
    let lines: [ReceiptLine]
    static func == (a: ReceiptScan, b: ReceiptScan) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

private struct SundayPriceReview: View {
    let lines: [BasketLine]
    let memory: PriceMemory
    @State private var values: [String: String]
    let save: ([String: Int]) -> Void
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    init(lines: [BasketLine], initial: [String: Int], memory: PriceMemory, save: @escaping ([String: Int]) -> Void) {
        self.lines = lines
        self.memory = memory
        self.save = save
        _values = State(initialValue: initial.mapValues(formatCents))
    }

    /// Lines with a price the household recorded before and nothing typed yet.
    private var rememberable: [BasketLine] {
        lines.filter { memory.matchedPrice(for: $0, storeID: PriceMemory.pilotStoreID) != nil && (values[$0.id] ?? "").isEmpty }
    }

    var body: some View {
        Form {
            Section {
                Text("Use the price for one matching pickup package at Walmart #100. Leave a row blank if the size differs or the item is unavailable.")
                if !rememberable.isEmpty {
                    Button("Fill in \(rememberable.count) \(rememberable.count == 1 ? "price" : "prices") you recorded before") {
                        for line in rememberable {
                            if let p = memory.matchedPrice(for: line, storeID: PriceMemory.pilotStoreID) {
                                values[line.id] = formatCents(p.cents)
                            }
                        }
                    }
                    .frame(minHeight: 44)
                }
            }
            ForEach(lines) { line in
                VStack(alignment: .leading) {
                    Text(line.name).font(.headline)
                    Text(line.packageLabel).font(.subheadline)
                    TextField("Price for one package", text: Binding(get: { values[line.id] ?? "" }, set: { values[line.id] = $0 }))
                        .keyboardType(.decimalPad)
                    if let last = memory.matchedPrice(for: line, storeID: PriceMemory.pilotStoreID) {
                        Text("You recorded \(formatCents(last.cents)) on \(last.recordedAt.formatted(date: .abbreviated, time: .omitted))\(last.fromReceipt ? " from a receipt" : "")")
                            .font(.footnote).foregroundStyle(Color.inkSecondary)
                    }
                }
            }
            if let error { Text(error).foregroundStyle(Color.danger) }
        }
        .screenBackground().navigationTitle("Shelf prices").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    do {
                        var prices: [String: Int] = [:]
                        for line in lines {
                            guard let raw = values[line.id], !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
                            prices[line.id] = try parseMoneyToCents(raw, field: line.name)
                        }
                        save(prices)
                        dismiss()
                    } catch { self.error = error.localizedDescription }
                }
            }
        }
    }
}


/// Everyday things to buy that aren't for the dinners. They have no price and never count toward
/// the dinner estimate or the budget. Whatever isn't bought this week carries over to next week.
private struct ExtrasSection: View {
    let week: SundayWeek
    let save: (SundayWeek) -> Void
    @State private var text = ""
    @FocusState private var typing: Bool

    var body: some View {
        let items = week.extras ?? []
        VStack(alignment: .leading, spacing: 8) {
            Kicker(items.isEmpty ? "Other things to buy" : "Other things to buy · \(items.filter(\.checked).count) of \(items.count)", color: .ink)
            VStack(spacing: 0) {
                ForEach(items) { item in
                    HStack(spacing: 14) {
                        Button { toggle(item.id) } label: {
                            HStack(spacing: 14) {
                                Image(systemName: item.checked ? "checkmark.circle.fill" : "circle")
                                    .font(.title).foregroundStyle(item.checked ? Color.action : Color.inputEdge)
                                    .accessibilityHidden(true)
                                Text(item.name).font(.system(.title3, weight: .semibold))
                                    .strikethrough(item.checked).foregroundStyle(item.checked ? Color.inkSecondary : Color.ink)
                                Spacer(minLength: 8)
                            }
                            .frame(minHeight: 56)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(item.checked ? "In cart" : "Not yet")
                        Button { remove(item.id) } label: {
                            Image(systemName: "xmark").font(.footnote.weight(.bold)).foregroundStyle(Color.inkSecondary)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remove \(item.name)")
                    }
                    .padding(.horizontal, 14)
                    Divider().padding(.leading, 62)
                }
                HStack(spacing: 10) {
                    Image(systemName: "plus").foregroundStyle(Color.action).accessibilityHidden(true)
                    TextField("Add milk, bread, anything else", text: $text)
                        .focused($typing)
                        .submitLabel(.done)
                        .onSubmit(add)
                        .accessibilityLabel("Add something else to buy")
                    if !text.trimmingCharacters(in: .whitespaces).isEmpty {
                        Button("Add", action: add).font(.body.weight(.semibold)).frame(minHeight: 44)
                    }
                }
                .padding(.horizontal, 14).frame(minHeight: 56)
            }
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            Text("Not part of the dinner estimate. Anything you don’t buy carries over to next week.")
                .font(.footnote).foregroundStyle(Color.inkSecondary)
        }
    }

    private func add() {
        var updated = week
        if updated.addExtra(text) { save(updated) }
        text = ""
        typing = true
    }

    private func toggle(_ id: UUID) {
        var updated = week
        guard let i = updated.extras?.firstIndex(where: { $0.id == id }) else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        updated.extras?[i].checked.toggle()
        save(updated)
    }

    private func remove(_ id: UUID) {
        var updated = week
        updated.extras?.removeAll { $0.id == id }
        if updated.extras?.isEmpty == true { updated.extras = nil }
        save(updated)
    }
}
