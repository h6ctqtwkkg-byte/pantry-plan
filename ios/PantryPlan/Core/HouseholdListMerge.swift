import Foundation

/// How two phones agree on one list's checkmarks. Each phone sends only what it changed since the
/// last time it synced, so two people ticking different items at once never undo each other.
enum HouseholdListMerge {
    /// The server's checkmarks after this phone's own changes since `lastSynced`.
    static func merged(server: Set<String>, local: Set<String>, lastSynced: Set<String>) -> Set<String> {
        let added = local.subtracting(lastSynced)
        let removed = lastSynced.subtracting(local)
        return server.union(added).subtracting(removed)
    }

    /// Only ids that are on the list count.
    static func clean(_ checked: Set<String>, items: [String]) -> Set<String> {
        checked.intersection(items)
    }
}
