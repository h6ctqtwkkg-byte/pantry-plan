import Foundation
import Security
import Darwin

/// The Mac shares a short-lived, device-local credential for this food-matching route only.
struct HaikuPairing {
    let baseURL: URL
    let token: String
    let fingerprint: String

    init(code: String) throws {
        let invalid = ValidationError("Paste the full pairing link from Easy Dinners on your Mac.", field: "pairing")
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.utf8.count < 300, let link = URLComponents(string: trimmed),
              link.scheme == "pantryplan", link.host == "pair", link.user == nil, link.password == nil,
              link.port == nil, link.path.isEmpty, let query = link.queryItems, query.count == 2,
              let host = query.first(where: { $0.name == "host" })?.value,
              let portText = query.first(where: { $0.name == "port" })?.value,
              let port = UInt16(portText), port > 0, String(port) == portText,
              let fragment = link.fragment else { throw invalid }
        let ip = host.split(separator: ".", omittingEmptySubsequences: false).compactMap { piece -> UInt8? in
            guard let value = UInt8(piece), String(value) == piece else { return nil }
            return value
        }
        let privateV4 = ip.count == 4 && ip.map(String.init).joined(separator: ".") == host &&
            (ip[0] == 10 || (ip[0] == 192 && ip[1] == 168) || (ip[0] == 172 && (16...31).contains(ip[1])))
        let localV6 = Self.onLocalIPv6Network(host)
        guard privateV4 || localV6 else { throw invalid }
        let authority = localV6 ? "[\(host)]" : host
        let keys = fragment.split(separator: ".", omittingEmptySubsequences: false)
        guard keys.count == 2, keys.allSatisfy({ s in
            s.utf8.count == 64 && s.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) }
        }), let url = URL(string: "https://\(authority):\(port)") else { throw invalid }
        baseURL = url
        fingerprint = String(keys[0])
        token = String(keys[1])
    }

    /// IPv6-only Wi-Fi uses globally scoped addresses. Accept a pairing on the phone's own /64.
    private static func onLocalIPv6Network(_ host: String) -> Bool {
        var target = in6_addr()
        guard inet_pton(AF_INET6, host, &target) == 1 else { return false }
        let prefix = withUnsafeBytes(of: &target) { Array($0.prefix(8)) }
        guard prefix[0] & 0xe0 == 0x20 || prefix[0] & 0xfe == 0xfc else { return false }
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0, let head else { return false }
        defer { freeifaddrs(head) }
        var cursor: UnsafeMutablePointer<ifaddrs>? = head
        while let current = cursor {
            let item = current.pointee
            cursor = item.ifa_next
            guard String(cString: item.ifa_name).hasPrefix("en"), let address = item.ifa_addr,
                  Int32(address.pointee.sa_family) == AF_INET6 else { continue }
            var local = UnsafeRawPointer(address).assumingMemoryBound(to: sockaddr_in6.self).pointee.sin6_addr
            if withUnsafeBytes(of: &local, { $0.prefix(8).elementsEqual(prefix) }) { return true }
        }
        return false
    }

    var client: HaikuFoodClient {
        HaikuFoodClient(baseURL: baseURL, pairingToken: token, certificateSHA256: fingerprint)
    }

    private static var keychainQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "local.pantryplan.haiku-pairing",
         kSecAttrAccount as String: "food-matcher"]
    }

    static func savedClient() -> HaikuFoodClient? {
        #if DEBUG && os(iOS)
        // Xcode can deliver the same ephemeral pairing link into this app's private container.
        // Import it on first use, including after an install while the phone was locked.
        if let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first {
            let file = library.appendingPathComponent("haiku-pairing-once.txt")
            if let code = try? String(contentsOf: file, encoding: .utf8),
               (try? save(code)) != nil { try? FileManager.default.removeItem(at: file) }
        }
        #endif
        var query = keychainQuery
        query[kSecReturnData as String] = true
        var found: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess, let data = found as? Data,
              let code = String(data: data, encoding: .utf8) else { return nil }
        return try? HaikuPairing(code: code).client
    }

    static func save(_ code: String) throws {
        _ = try HaikuPairing(code: code)
        let value: [String: Any] = [kSecValueData as String: Data(code.utf8),
                                    kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        var result = SecItemUpdate(keychainQuery as CFDictionary, value as CFDictionary)
        if result == errSecItemNotFound {
            result = SecItemAdd(keychainQuery.merging(value) { _, b in b } as CFDictionary, nil)
        }
        guard result == errSecSuccess else {
            throw ValidationError("The pairing could not be saved. Unlock your phone and try again.", field: "pairing")
        }
    }
}
