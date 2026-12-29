import Foundation
import Security

/// Stores the feeder address and password in the iOS Keychain.
enum Keychain {
    struct Failure: LocalizedError {
        let status: OSStatus
        var errorDescription: String? { "Your sign-in couldn’t be saved on this iPhone (\(status))." }
    }

    private static let item: [CFString: Any] = [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: "Perch",
        kSecAttrAccount: "server",
    ]

    static func load() -> PerchServer? {
        var query = item
        query[kSecReturnData] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data
        else { return nil }
        return try? JSONDecoder().decode(PerchServer.self, from: data)
    }

    static func save(_ server: PerchServer) throws {
        clear()
        var query = item
        query[kSecValueData] = try JSONEncoder().encode(server)
        query[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw Failure(status: status) }
    }

    static func clear() {
        SecItemDelete(item as CFDictionary)
    }
}
