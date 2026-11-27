import CloudKit
import SwiftUI
import UIKit

/// One shopping list on two phones, through the household's own iCloud. The person who shares it
/// keeps planning; everyone they invite sees the same list and can tick items off. Only grocery
/// names and package counts are shared: no prices, budget, pantry or anything else.
@MainActor
final class HouseholdListSync: ObservableObject {
    static let shared = HouseholdListSync()
    static let containerID = "iCloud.local.pantryplan.PantryPlan"
    static let zoneName = "HouseholdList"
    static let recordName = "current-list"
    static let recordType = "PantryList"
    private static let stateKey = "kitchen.sharedList.v1"

    enum Role: String, Codable { case owner, member }
    struct Membership: Codable, Equatable {
        var role: Role
        var zoneOwner: String
        var lastSyncedKey: String = ""
        var lastSynced: Set<String> = []
    }

    @Published private(set) var membership: Membership?
    /// For someone invited: the shared list as last fetched.
    @Published private(set) var remote: PantrySnapshot?
    @Published var problem: String?
    @Published private(set) var busy = false

    private var syncing = false
    private lazy var container = CKContainer(identifier: HouseholdListSync.containerID)

    private init() {
        membership = UserDefaults.standard.data(forKey: Self.stateKey).flatMap { try? JSONDecoder().decode(Membership.self, from: $0) }
    }

    private func store(_ value: Membership?) {
        membership = value
        if let value, let data = try? JSONEncoder().encode(value) { UserDefaults.standard.set(data, forKey: Self.stateKey) }
        else { UserDefaults.standard.removeObject(forKey: Self.stateKey) }
    }

    private var zoneID: CKRecordZone.ID {
        CKRecordZone.ID(zoneName: Self.zoneName, ownerName: membership?.zoneOwner ?? CKCurrentUserDefaultName)
    }
    private var database: CKDatabase {
        membership?.role == .member ? container.sharedCloudDatabase : container.privateCloudDatabase
    }

    // MARK: Sharing

    /// Creates (or reopens) the household share and shows Apple's sharing sheet.
    func share(_ snapshot: PantrySnapshot) async {
        busy = true
        defer { busy = false }
        do {
            guard try await container.accountStatus() == .available else {
                problem = "Sign in to iCloud on this iPhone to share the list."
                return
            }
            let db = container.privateCloudDatabase
            let zone = CKRecordZone(zoneName: Self.zoneName)
            _ = try await db.modifyRecordZones(saving: [zone], deleting: [])
            let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zone.zoneID)
            let share: CKShare
            if let existing = try? await db.record(for: shareID) as? CKShare {
                share = existing
            } else {
                let created = CKShare(recordZoneID: zone.zoneID)
                created[CKShare.SystemFieldKey.title] = "Easy Dinners grocery list" as CKRecordValue
                created.publicPermission = .none
                _ = try await db.modifyRecords(saving: [created], deleting: [])
                share = created
            }
            store(Membership(role: .owner, zoneOwner: CKCurrentUserDefaultName))
            await sync(local: snapshot, force: true)
            present(share)
        } catch {
            problem = "The list couldn’t be shared. Check iCloud and your connection, then try again."
        }
    }

    private func present(_ share: CKShare) {
        let controller = UICloudSharingController(share: share, container: container)
        controller.availablePermissions = [.allowPrivate, .allowReadWrite]
        controller.delegate = SharingDelegate.shared
        topViewController()?.present(controller, animated: true)
    }

    private func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive }
        var top = scene?.keyWindow?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }

    /// Someone opened the invitation link.
    func accept(_ metadata: CKShare.Metadata) async {
        do {
            let accepting = CKContainer(identifier: metadata.containerIdentifier)
            _ = try await accepting.accept(metadata)
            store(Membership(role: .member, zoneOwner: metadata.share.recordID.zoneID.ownerName))
            await refreshRemote()
        } catch {
            problem = "The shared list couldn’t be opened. Ask for a new invitation."
        }
    }

    /// Stops sharing (owner) or leaves (member). Nothing on this phone's own list changes.
    func leave() async {
        guard let membership else { return }
        if membership.role == .owner {
            _ = try? await container.privateCloudDatabase.modifyRecordZones(saving: [], deleting: [zoneID])
        } else if let share = try? await container.sharedCloudDatabase.record(for: CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zoneID)) {
            _ = try? await container.sharedCloudDatabase.modifyRecords(saving: [], deleting: [share.recordID])
        }
        store(nil)
        remote = nil
    }

    func stoppedSharingElsewhere() { store(nil); remote = nil }

    // MARK: Syncing

    /// The sharer's phone: publish the list, merge ticks both ways, apply the result locally.
    func sync(local: PantrySnapshot, force: Bool = false) async {
        guard var state = membership, state.role == .owner, !local.listKey.isEmpty, !syncing else { return }
        syncing = true
        defer { syncing = false }
        let localChecked = Set(local.items.filter(\.checked).map(\.id))
        for _ in 0..<3 {
            do {
                let recordID = CKRecord.ID(recordName: Self.recordName, zoneID: zoneID)
                let existing = try? await database.record(for: recordID)
                let record = existing ?? CKRecord(recordType: Self.recordType, recordID: recordID)
                let serverKey = record["listKey"] as? String
                let serverChecked = Set(decodeIDs(record["checkedJSON"] as? String))
                let result: Set<String>
                if serverKey != local.listKey || state.lastSyncedKey != local.listKey || force && existing == nil {
                    result = localChecked
                } else {
                    result = HouseholdListMerge.clean(
                        HouseholdListMerge.merged(server: serverChecked, local: localChecked, lastSynced: state.lastSynced),
                        items: local.items.map(\.id))
                }
                let itemsChanged = existing == nil || serverKey != local.listKey
                if itemsChanged || result != serverChecked {
                    write(local, checked: result, into: record)
                    _ = try await database.modifyRecords(saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged)
                }
                state.lastSyncedKey = local.listKey
                state.lastSynced = result
                store(state)
                if result != localChecked { PantrySnapshotBuilder.setAllChecked(result, listKey: local.listKey) }
                problem = nil
                return
            } catch let error as CKError where error.code == .serverRecordChanged {
                continue
            } catch let error as CKError where [.zoneNotFound, .userDeletedZone].contains(error.code) {
                stoppedSharingElsewhere()
                return
            } catch {
                return
            }
        }
    }

    /// An invited phone: fetch the shared list.
    func refreshRemote() async {
        guard membership?.role == .member else { return }
        do {
            let record = try await database.record(for: CKRecord.ID(recordName: Self.recordName, zoneID: zoneID))
            remote = snapshot(from: record)
            problem = nil
        } catch let error as CKError where [.zoneNotFound, .userDeletedZone, .unknownItem].contains(error.code) {
            problem = "The shared list isn’t available anymore."
        } catch {
            problem = "Couldn’t reach iCloud. The list will update when you’re back online."
        }
    }

    /// An invited phone ticks one item. Retries if someone else changed the list at the same moment.
    func toggle(_ id: String, checked: Bool) async {
        guard membership?.role == .member else { return }
        if var list = remote, let i = list.items.firstIndex(where: { $0.id == id }) {
            list.items[i].checked = checked
            remote = list
        }
        for _ in 0..<3 {
            do {
                let record = try await database.record(for: CKRecord.ID(recordName: Self.recordName, zoneID: zoneID))
                var ids = Set(decodeIDs(record["checkedJSON"] as? String))
                if checked { ids.insert(id) } else { ids.remove(id) }
                record["checkedJSON"] = encodeIDs(ids) as CKRecordValue
                record["updatedAt"] = Date() as CKRecordValue
                _ = try await database.modifyRecords(saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged)
                remote = snapshot(from: record)
                return
            } catch let error as CKError where error.code == .serverRecordChanged {
                continue
            } catch {
                problem = "That tick didn’t reach iCloud. Try again when you’re online."
                return
            }
        }
    }

    // MARK: Record fields

    private struct SharedItem: Codable { let id: String; let name: String; let detail: String }

    private func write(_ local: PantrySnapshot, checked: Set<String>, into record: CKRecord) {
        let items = local.items.map { SharedItem(id: $0.id, name: $0.name, detail: $0.detail) }
        record["listKey"] = local.listKey as CKRecordValue
        record["itemsJSON"] = (String(data: (try? JSONEncoder().encode(items)) ?? Data(), encoding: .utf8) ?? "[]") as CKRecordValue
        record["checkedJSON"] = encodeIDs(checked) as CKRecordValue
        record["updatedAt"] = Date() as CKRecordValue
    }

    private func snapshot(from record: CKRecord) -> PantrySnapshot {
        let items = (record["itemsJSON"] as? String).flatMap { try? JSONDecoder().decode([SharedItem].self, from: Data($0.utf8)) } ?? []
        let checked = Set(decodeIDs(record["checkedJSON"] as? String))
        return PantrySnapshot(tonight: nil, tonightNumber: nil, cooked: 0, dinners: 0,
                              listKey: record["listKey"] as? String ?? "",
                              items: items.map { .init(id: $0.id, name: $0.name, detail: $0.detail, checked: checked.contains($0.id)) },
                              updatedAt: record["updatedAt"] as? Date ?? Date())
    }

    private func encodeIDs(_ ids: Set<String>) -> String {
        String(data: (try? JSONEncoder().encode(ids.sorted())) ?? Data(), encoding: .utf8) ?? "[]"
    }
    private func decodeIDs(_ text: String?) -> [String] {
        text.flatMap { try? JSONDecoder().decode([String].self, from: Data($0.utf8)) } ?? []
    }
}

private final class SharingDelegate: NSObject, UICloudSharingControllerDelegate {
    static let shared = SharingDelegate()
    func itemTitle(for csc: UICloudSharingController) -> String? { "Easy Dinners grocery list" }
    func cloudSharingController(_ csc: UICloudSharingController, failedToSaveShareWithError error: Error) {}
    func cloudSharingControllerDidStopSharing(_ csc: UICloudSharingController) {
        Task { @MainActor in HouseholdListSync.shared.stoppedSharingElsewhere() }
    }
}

/// Accepts household list invitations, which iOS hands to the scene.
final class PantryAppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        WatchBridge.shared.activate()
        return true
    }

    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = PantrySceneDelegate.self
        return configuration
    }
}

final class PantrySceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        if let metadata = options.cloudKitShareMetadata {
            Task { @MainActor in await HouseholdListSync.shared.accept(metadata) }
        }
    }

    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith metadata: CKShare.Metadata) {
        Task { @MainActor in await HouseholdListSync.shared.accept(metadata) }
    }
}

/// Shop's household list controls: share this list, or open a list someone shared.
struct HouseholdListPanel: View {
    let snapshot: PantrySnapshot
    @ObservedObject private var sync = HouseholdListSync.shared
    @State private var showRemote = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            switch sync.membership?.role {
            case .member:
                Button { showRemote = true } label: {
                    Label("Open your household’s shared list", systemImage: "person.2.badge.gearshape")
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .font(.body.weight(.semibold))
            case .owner:
                Label("Shared with your household. Ticks show on every phone.", systemImage: "person.2.fill")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.ink)
                Button("Manage sharing") { Task { await sync.share(snapshot) } }
                    .buttonStyle(ChipStyle())
            case nil:
                Button { Task { await sync.share(snapshot) } } label: {
                    Label(sync.busy ? "Getting the list ready…" : "Share this list with your household", systemImage: "person.2")
                }
                .buttonStyle(ChipStyle())
                .disabled(sync.busy || snapshot.items.isEmpty)
                Text("Through iCloud. Only grocery names and amounts are shared, not prices or your budget.")
                    .font(.footnote).foregroundStyle(Color.inkSecondary)
            }
            if let problem = sync.problem { WarningText(text: problem) }
        }
        .sheet(isPresented: $showRemote) { SharedListSheet().presentedTint() }
    }
}

/// The list someone in the household shared, for an invited phone.
struct SharedListSheet: View {
    @ObservedObject private var sync = HouseholdListSync.shared
    @Environment(\.dismiss) private var dismiss
    @State private var confirmLeave = false

    var body: some View {
        NavigationStack {
            List {
                if let list = sync.remote {
                    Section {
                        Text("\(list.inCart) of \(list.items.count) in the cart")
                            .font(.system(.title3, design: .rounded, weight: .bold)).foregroundStyle(Color.ink)
                    }
                    Section {
                        ForEach(list.items) { item in
                            Button { Task { await sync.toggle(item.id, checked: !item.checked) } } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: item.checked ? "checkmark.circle.fill" : "circle")
                                        .font(.title2).foregroundStyle(item.checked ? Color.action : Color.inputEdge)
                                        .accessibilityHidden(true)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.name).strikethrough(item.checked).foregroundStyle(Color.ink)
                                        Text(item.detail).font(.subheadline).foregroundStyle(Color.inkSecondary)
                                    }
                                }
                                .frame(minHeight: 52)
                            }
                            .accessibilityValue(item.checked ? "In cart" : "Not yet")
                        }
                    }
                } else {
                    Text("Loading the shared list…").foregroundStyle(Color.inkSecondary)
                }
                if let problem = sync.problem { WarningText(text: problem) }
                Section {
                    Button("Leave this shared list", role: .destructive) { confirmLeave = true }
                }
            }
            .screenBackground()
            .navigationTitle("Household list").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .refreshable { await sync.refreshRemote() }
            .task {
                // Stays current while open; stops when the sheet closes.
                while !Task.isCancelled {
                    await sync.refreshRemote()
                    try? await Task.sleep(for: .seconds(10))
                }
            }
            .confirmationDialog("Leave the household list?", isPresented: $confirmLeave, titleVisibility: .visible) {
                Button("Leave", role: .destructive) { Task { await sync.leave(); dismiss() } }
            } message: { Text("You can join again from a new invitation.") }
        }
    }
}
