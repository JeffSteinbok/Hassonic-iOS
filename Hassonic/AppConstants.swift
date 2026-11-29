import Foundation

/// Names the app shares with Home Assistant and with earlier installs, kept
/// in one place. Changing one strands what an existing install saved under it.
enum AppConstants {
    /// The dashboard file in Home Assistant's `www` folder: what the
    /// connect screen says, or else `CONFIG_NAME` from Config/*.xcconfig. The
    /// Dev app (Debug builds) defaults to its own, `<name>-dev.yaml`, so
    /// trying a change there leaves the release app's untouched.
    static var configFileName: String { ServerSettings.dashboardFile }
    /// Where Home Assistant serves it, relative to the base URL.
    static var configURLPath: String { "local/\(configFileName)" }
}

/// UserDefaults keys.
enum StorageKeys {
    /// The last config that fetched and validated.
    static let lastKnownGoodConfig = "hassonic.dashboard.lastKnownGoodYAML"
    static let lastSelectedTab = "hassonic.lastSelectedTab"
    /// Server, push token and relay of the last push registration that took,
    /// so a reconnect doesn't register again.
    static let pushRegistration = "hassonic.push.registration"
    /// The media account picked on the Music tab. An old name, kept so the
    /// pick survives an update.
    static let selectedMediaAccount = "selectedSpotifyAccountId"

    /// The zone last picked for an account, for when Home Assistant omits
    /// `source` while paused.
    static func lastPlayOnSource(account entityId: String) -> String {
        "lastPlayOnSourceName_\(entityId)"
    }

    /// The speaker picked on the Music tab's start layout for an account.
    static func musicStartTarget(account entityId: String) -> String {
        "musicStartTarget_\(entityId)"
    }

    /// What was last played from the app on an account, newest first.
    static func recentMusic(account entityId: String) -> String {
        "hassonic.recentMusic_\(entityId)"
    }
}
