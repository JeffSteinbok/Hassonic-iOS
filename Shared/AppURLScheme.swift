import Foundation

/// The app's own link scheme, `APP_URL_SCHEME` in Config/*.xcconfig (Info.plist
/// `HassonicURLScheme`, in the app and the widget extension). Each build has
/// its own, so two builds on one phone (the public Hassonic and a household's
/// own) don't both claim `hassonic://`, which iOS would hand to either.
enum AppURLScheme {
    /// What links are built with, and what sign-in returns to
    /// (`<scheme>://auth-callback`).
    static let current = resolve(infoValue: Bundle.main.object(forInfoDictionaryKey: "HassonicURLScheme"))

    /// The original scheme. Links that reach the app some other way than iOS
    /// opening them (a notification's `url`, Home Assistant automations
    /// written before a build had its own scheme) may still use it.
    static let legacy = "hassonic"

    /// Every scheme the app follows when a link reaches it.
    static var accepted: Set<String> { [current, legacy] }

    /// A link into this build: `<scheme>://<path>`.
    static func url(_ path: String) -> URL? {
        URL(string: "\(current)://\(path)")
    }

    static func resolve(infoValue: Any?) -> String {
        guard let value = (infoValue as? String)?.trimmingCharacters(in: .whitespaces).lowercased(),
              !value.isEmpty, !value.hasPrefix("$("),
              value.first?.isLetter == true,
              value.allSatisfy({ $0.isLetter || $0.isNumber || "+-.".contains($0) }) else { return legacy }
        return value
    }
}
