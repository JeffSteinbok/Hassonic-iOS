import Foundation

/// What a server's connection settings say beyond its URL: which dashboard
/// file to read from its www folder, and which sign-in client ID page to
/// sign in with. Both default to what the build was made with (Info.plist's
/// `ConfigFileName` and `HAOAuthClientID`, from Config/*.xcconfig), and are
/// saved in the Keychain with the server only when someone changes them, so
/// an install that never touched them keeps following the build.
enum ServerSettings {
    static var defaultDashboardFile: String {
        Bundle.main.object(forInfoDictionaryKey: "ConfigFileName") as? String ?? "hassonic/dashboard.yaml"
    }

    static var defaultOAuthClientID: String {
        Bundle.main.object(forInfoDictionaryKey: "HAOAuthClientID") as? String ?? ""
    }

    /// The dashboard file the app reads, relative to `/local/`.
    static var dashboardFile: String {
        KeychainStore.loadDashboardFile().flatMap(normalizedDashboardFile) ?? defaultDashboardFile
    }

    /// The client ID the saved tokens were issued to, and the one a refresh
    /// has to send.
    static var oauthClientID: String {
        KeychainStore.loadOAuthClientID().flatMap(normalizedClientID) ?? defaultOAuthClientID
    }

    /// What someone typed as the dashboard file, as a path under `/local/`:
    /// trimmed, without a leading `/local/`, `www/` or `/config/www/` (people
    /// copy any of them),
    /// and with `.yaml` added when there's no `.yaml` or `.yml`. Nil for
    /// nothing, or for a path that would leave the www folder.
    static func normalizedDashboardFile(_ input: String) -> String? {
        var name = input.trimmingCharacters(in: .whitespacesAndNewlines)
        while name.hasPrefix("/") { name.removeFirst() }
        for prefix in ["config/www/", "local/", "www/"] where name.lowercased().hasPrefix(prefix) {
            name.removeFirst(prefix.count)
        }
        guard !name.isEmpty, !name.hasSuffix("/"),
              !name.split(separator: "/").contains(".."),
              name.rangeOfCharacter(from: CharacterSet(charactersIn: "\\?#")) == nil else { return nil }
        let lowercased = name.lowercased()
        if !lowercased.hasSuffix(".yaml") && !lowercased.hasSuffix(".yml") {
            name += ".yaml"
        }
        return name
    }

    /// A client ID is the address of a web page (IndieAuth): http or https,
    /// with a host and no fragment. Typed without a scheme, https is assumed.
    /// Otherwise it's kept exactly as typed, because Home Assistant ties
    /// refresh tokens to the exact string, trailing slash and all.
    static func normalizedClientID(_ input: String) -> String? {
        var value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        if !value.contains("://") { value = "https://" + value }
        guard let components = URLComponents(string: value),
              let scheme = components.scheme?.lowercased(), ["http", "https"].contains(scheme),
              let host = components.host, !host.isEmpty,
              components.fragment == nil, components.user == nil else { return nil }
        return value
    }

    /// What to save for a setting: nil when it's the build's default, so a
    /// later build with a different default still applies.
    static func storedValue(_ value: String, default defaultValue: String) -> String? {
        value == defaultValue ? nil : value
    }

    /// Saves both with the server, as the connect screen does on sign-in.
    static func save(dashboardFile: String, oauthClientID: String) {
        KeychainStore.saveDashboardFile(storedValue(dashboardFile, default: defaultDashboardFile))
        KeychainStore.saveOAuthClientID(storedValue(oauthClientID, default: defaultOAuthClientID))
    }
}

/// Push notifications need a Firebase project and a relay, which the public
/// Hassonic app doesn't have, so its build turns them off (`PUSH_ENABLED` in
/// Config/Public.xcconfig): no Firebase, no permission prompt, no relay field.
enum PushSupport {
    static var isEnabled: Bool {
        isEnabled(infoValue: Bundle.main.object(forInfoDictionaryKey: "HassonicPushEnabled"))
    }

    /// Info.plist carries the build setting as a string ("YES"/"NO"); a
    /// build that doesn't set it keeps push, as before the setting existed.
    static func isEnabled(infoValue: Any?) -> Bool {
        switch infoValue {
        case let value as Bool: return value
        case let value as String: return !["NO", "FALSE", "0"].contains(value.uppercased())
        default: return true
        }
    }
}
