// Keeps private review notes in the Keychain, readable only while the device is unlocked and never synced.
// Shiproom holds no AI provider credential: those stay in AI Wallet, in the browser.

import Foundation
import Security
import ShiproomCore

struct KeychainSecretStore: SecretStore {
    let service: String

    init(service: String = "com.allstartechnologies.shiproomdemo.notes") {
        self.service = service
    }

    private func query(_ key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
        ]
    }

    func read(_ key: String) throws -> String? {
        var lookup = query(key)
        lookup[kSecReturnData as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(lookup as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw SecretStoreError.unexpectedStatus(Int(status)) }
        guard let data = item as? Data, let text = String(data: data, encoding: .utf8) else {
            throw SecretStoreError.invalidData
        }
        return text
    }

    func write(_ value: String, for key: String) throws {
        let data = Data(value.utf8)
        let update = [kSecValueData as String: data]
        var status = SecItemUpdate(query(key) as CFDictionary, update as CFDictionary)
        if status == errSecItemNotFound {
            var add = query(key)
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            status = SecItemAdd(add as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw SecretStoreError.unexpectedStatus(Int(status)) }
    }

    func delete(_ key: String) throws {
        let status = SecItemDelete(query(key) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw SecretStoreError.unexpectedStatus(Int(status))
        }
    }
}
