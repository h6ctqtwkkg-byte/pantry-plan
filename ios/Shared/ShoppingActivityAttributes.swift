#if os(iOS)
import ActivityKit
import Foundation

/// The Lock Screen and Dynamic Island cart count while shopping in the store.
/// The shopper starts it from Shop; it ends when everything is in the cart or they stop it.
struct ShoppingActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var inCart: Int
        var total: Int
        /// The next grocery still to find, in aisle order.
        var next: String?
    }

    var title: String
}
#endif
