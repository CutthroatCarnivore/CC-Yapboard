import Foundation
import Security

/// Passes settings and transcripts between the app and the keyboard.
/// Sideload signers change App Group names, so the group is looked up from the signing
/// profile, and the shared keychain is used as a second route.
public enum SharedStore {
    private static let preferredGroup = "group.com.cutthroatcarnivore.yapboard"
    private static let service = "cc.yapboard"

    private struct Box: Codable { var stamp: TimeInterval; var data: Data }

    private static let folder: URL? = {
        var groups = [preferredGroup]
        if let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
           let data = try? Data(contentsOf: url) {
            groups += profileGroups(data)
        }
        for group in groups {
            if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) { return url }
        }
        return nil
    }()

    public static func profileGroups(_ data: Data) -> [String] {
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex),
              let plist = try? PropertyListSerialization.propertyList(from: data[start.lowerBound..<end.upperBound], format: nil) as? [String: Any],
              let rights = plist["Entitlements"] as? [String: Any],
              let groups = rights["com.apple.security.application-groups"] as? [String] else { return [] }
        return groups.filter { !$0.contains("*") }.sorted()
    }

    public static func save<T: Encodable>(_ value: T, as key: String) {
        guard let data = try? JSONEncoder().encode(value),
              let box = try? JSONEncoder().encode(Box(stamp: Date().timeIntervalSince1970, data: data)) else { return }
        if let folder { try? box.write(to: folder.appendingPathComponent("\(key).json"), options: .atomic) }
        writeKeychain(box, key)
    }

    public static func load<T: Decodable>(_ type: T.Type, _ key: String) -> T? {
        let file = folder.flatMap { try? Data(contentsOf: $0.appendingPathComponent("\(key).json")) }
        let boxes = [file, readKeychain(key)].compactMap { $0 }.compactMap { try? JSONDecoder().decode(Box.self, from: $0) }
        guard let newest = boxes.max(by: { $0.stamp < $1.stamp }) else { return nil }
        return try? JSONDecoder().decode(type, from: newest.data)
    }

    public static var settings: YapSettings {
        get { load(YapSettings.self, "settings") ?? YapSettings() }
        set { save(newValue, as: "settings") }
    }

    public static var handoff: Handoff? {
        get {
            guard let value = load(Handoff.self, "handoff"), !value.text.isEmpty, value.isFresh() else { return nil }
            return value
        }
        set { save(newValue ?? Handoff(text: ""), as: "handoff") }
    }

    private static func query(_ key: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: key]
    }

    private static func writeKeychain(_ data: Data, _ key: String) {
        let update = SecItemUpdate(query(key) as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if update == errSecItemNotFound {
            var item = query(key)
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            SecItemAdd(item as CFDictionary, nil)
        }
    }

    private static func readKeychain(_ key: String) -> Data? {
        var item = query(key)
        item[kSecReturnData as String] = true
        item[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        return SecItemCopyMatching(item as CFDictionary, &out) == errSecSuccess ? out as? Data : nil
    }
}
