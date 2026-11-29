import Foundation

// A `tv_remote` card drives up to two devices, a TV and a box plugged into it,
// each from its own panel that is always on screen. How a device spells each
// key is its `kind`, below.

/// A brand the remote knows how to speak to. Each is one Home Assistant
/// integration's `remote.send_command` vocabulary.
enum TVRemoteDeviceKind: String, Decodable, Equatable {
    /// SamsungTV Smart (HACS) or HA's built-in Samsung Smart TV integration;
    /// both take the same key codes.
    case samsung
    /// The `xfinity_remote` custom integration.
    case xfinity

    var displayName: String {
        switch self {
        case .samsung: return "Samsung TV"
        case .xfinity: return "Xfinity"
        }
    }

    /// Sources that are an input rather than an app. The TV's media player
    /// lists both in `source_list`, and Samsung reports any HDMI port, the
    /// tuner and AirPlay all as `TV/HDMI`.
    func isInput(_ source: String) -> Bool {
        let source = source.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        switch self {
        case .samsung:
            return ["TV", "HDMI", "TV/HDMI"].contains(source) || source.hasPrefix("HDMI")
        case .xfinity:
            return false
        }
    }

    /// Keys that switch to an input rather than open something, e.g.
    /// `KEY_HDMI2`, or SamsungTV Smart's SmartThings `ST_HDMI2`.
    func isInputKey(_ key: String) -> Bool {
        let key = key.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        switch self {
        case .samsung:
            return ["KEY_TV", "ST_TV"].contains(key) || key.hasPrefix("KEY_HDMI") || key.hasPrefix("ST_HDMI")
        case .xfinity:
            return false
        }
    }

    /// Positive identification only. A source list also contains user-renamed
    /// HDMI inputs, so membership alone is not evidence that a source is an app.
    func isKnownApp(_ source: String) -> Bool {
        guard self == .samsung else { return false }
        return ["netflix", "youtube", "youtube tv", "prime video", "amazon prime video",
                "hulu", "disney+", "apple tv", "apple tv+", "hbo max", "max",
                "peacock tv", "paramount+", "spotify - music and podcasts",
                "xfinity stream", "internet", "plex - free movies ＆ tv", "mlb",
                "tubi - free movies ＆ tv", "sling tv", "freevee"].contains(source.lowercased())
    }

}

/// Which of the card's two panels.
enum TVRemoteSide: String, Equatable {
    case tv, box
}

/// The keys the panels draw.
enum TVRemoteKey: CaseIterable {
    case power
    case volumeUp, volumeDown, mute
    case up, down, left, right, ok
    case back, home, exit, info, guide, menu
    case pageUp, pageDown
    case channelUp, channelDown
    case rewind, playPause, fastForward, record
    case keyA, keyB, keyC, keyD
    /// On the number pad: the previous channel, and confirm.
    case lastChannel, enter

    init(_ direction: RemoteDirection) {
        switch direction {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .ok: self = .ok
        }
    }

    /// Its name in the config: the case name, e.g. `playPause`.
    init?(name: String) {
        guard let key = Self.allCases.first(where: { "\($0)" == name }) else { return nil }
        self = key
    }

    /// The symbol it's drawn with where the card doesn't draw it specially,
    /// e.g. on the Lock Screen.
    var systemImage: String {
        switch self {
        case .power: return "power"
        case .volumeUp: return "speaker.wave.3.fill"
        case .volumeDown: return "speaker.wave.1.fill"
        case .mute: return "speaker.slash.fill"
        case .up: return "chevron.up"
        case .down: return "chevron.down"
        case .left: return "chevron.left"
        case .right: return "chevron.right"
        case .ok, .enter: return "circle"
        case .back, .lastChannel: return "arrow.uturn.backward"
        case .home: return "house"
        case .exit: return "xmark"
        case .info: return "info"
        case .guide: return "list.bullet.rectangle"
        case .menu: return "line.3.horizontal"
        case .pageUp: return "chevron.up.2"
        case .pageDown: return "chevron.down.2"
        case .channelUp: return "plus"
        case .channelDown: return "minus"
        case .rewind: return "backward.fill"
        case .playPause: return "playpause.fill"
        case .fastForward: return "forward.fill"
        case .record: return "record.circle"
        case .keyA: return "a.circle"
        case .keyB: return "b.circle"
        case .keyC: return "c.circle"
        case .keyD: return "d.circle"
        }
    }

    /// The command for this key on `kind`, or nil if it has none. Samsung
    /// play/pause is nil too: it has no single key code (see
    /// `TVRemoteAction.samsungPlayPause`).
    func command(on kind: TVRemoteDeviceKind) -> String? {
        switch kind {
        case .xfinity:
            switch self {
            // Xfinity's TV keys go over HDMI-CEC, which not every TV honours.
            case .power: return "tv_power_off"
            case .volumeUp: return "volume_up"
            case .volumeDown: return "volume_down"
            case .mute: return "tv_mute"
            case .up: return "up"
            case .down: return "down"
            case .left: return "left"
            case .right: return "right"
            case .ok, .enter: return "ok"
            // X1 has no separate Back: `last` (PREV) is both.
            case .back, .lastChannel: return "last"
            // The "xfinity" button opens the main menu.
            case .home, .menu: return "menu"
            case .exit: return "exit"
            case .info: return "info"
            case .guide: return "guide"
            case .pageUp: return "page_up"
            case .pageDown: return "page_down"
            case .channelUp: return "channel_up"
            case .channelDown: return "channel_down"
            case .rewind: return "rewind"
            case .playPause: return "play_pause"
            case .fastForward: return "fast_forward"
            case .record: return "record"
            case .keyA: return "key_a"
            case .keyB: return "key_b"
            case .keyC: return "key_c"
            case .keyD: return "key_d"
            }
        case .samsung:
            switch self {
            case .power: return "KEY_POWER"
            case .volumeUp: return "KEY_VOLUP"
            case .volumeDown: return "KEY_VOLDOWN"
            case .mute: return "KEY_MUTE"
            case .up: return "KEY_UP"
            case .down: return "KEY_DOWN"
            case .left: return "KEY_LEFT"
            case .right: return "KEY_RIGHT"
            case .ok, .enter: return "KEY_ENTER"
            case .back: return "KEY_RETURN"
            case .home: return "KEY_HOME"
            case .menu: return "KEY_MENU"
            case .exit: return "KEY_EXIT"
            case .info: return "KEY_INFO"
            case .guide: return "KEY_GUIDE"
            case .lastChannel: return "KEY_PRECH"
            case .pageUp, .pageDown: return nil
            case .channelUp: return "KEY_CHUP"
            case .channelDown: return "KEY_CHDOWN"
            case .rewind: return "KEY_REWIND"
            case .playPause: return nil
            case .fastForward: return "KEY_FF"
            case .record: return "KEY_REC"
            case .keyA: return "KEY_RED"
            case .keyB: return "KEY_GREEN"
            case .keyC: return "KEY_YELLOW"
            case .keyD: return "KEY_CYAN"
            }
        }
    }

    /// A number key's command on `kind`.
    static func digit(_ digit: Int, on kind: TVRemoteDeviceKind) -> String {
        switch kind {
        case .xfinity: return "number_\(digit)"
        case .samsung: return "KEY_\(digit)"
        }
    }

    var label: String {
        switch self {
        case .power: return "Power"
        case .volumeUp: return "Volume Up"
        case .volumeDown: return "Volume Down"
        case .mute: return "Mute"
        case .up: return "Up"
        case .down: return "Down"
        case .left: return "Left"
        case .right: return "Right"
        case .ok: return "OK"
        case .back: return "Back"
        case .home: return "Home"
        case .exit: return "Exit"
        case .info: return "Info"
        case .guide: return "Guide"
        case .menu: return "Menu"
        case .pageUp: return "Page Up"
        case .pageDown: return "Page Down"
        case .channelUp: return "Channel Up"
        case .channelDown: return "Channel Down"
        case .rewind: return "Rewind"
        case .playPause: return "Play/Pause"
        case .fastForward: return "Fast Forward"
        case .record: return "Record"
        case .keyA: return "A"
        case .keyB: return "B"
        case .keyC: return "C"
        case .keyD: return "D"
        case .lastChannel: return "Last Channel"
        case .enter: return "Enter"
        }
    }
}

/// One thing to ask Home Assistant for.
enum TVRemoteAction: Equatable {
    case send(remote: String, command: String)
    case mediaPlayPause(mediaPlayer: String)
    /// Samsung with no media player: alternate KEY_PAUSE and KEY_PLAY.
    case samsungPlayPause(remote: String)
    case runScript(script: String)
    /// What you'd say into the box's voice remote, as text ("watch ESPN").
    case sendText(remote: String, text: String)
    /// `media_player.select_source`, turning the TV on first if it's off:
    /// with `powerScript` if there is one, else `media_player.turn_on`.
    case openApp(mediaPlayer: String, source: String, powerScript: String?)
    /// `remote.send_command` with `key`, turning the TV on first the same
    /// way: an app tile that's a key, e.g. `KEY_HDMI2` for one input.
    case openAppKey(mediaPlayer: String, remote: String, key: String, powerScript: String?)
    /// `script.turn_on` for `script`, turning the TV on first the same way:
    /// an app tile that's a script, e.g. one that blasts the TV's IR code
    /// for one HDMI port.
    case openAppScript(mediaPlayer: String, script: String, powerScript: String?)
    /// `media_player.play_media` with type `app` and the app's ID, turning
    /// the TV on first the same way: for an app whose `source` name the
    /// integration maps to the wrong app.
    case openAppId(mediaPlayer: String, appId: String, powerScript: String?)

    /// Opening an app: it may have to wait for the TV to turn on.
    var wakesTV: Bool {
        switch self {
        case .openApp, .openAppKey, .openAppScript, .openAppId: return true
        default: return false
        }
    }
}

/// The `tv_remote` card.
///
///     - type: tv_remote
///       title: Family Room
///       tv:  { kind: samsung, remote: remote.tv, mediaPlayer: media_player.tv }
///       box: { kind: xfinity, remote: remote.xfinity }
///       lockScreen: [open, tv.playPause, box.playPause]
///
/// A TV with a media player can also have `apps`, a page of tiles beside the
/// box's keys that each open one: `{ name: Netflix, color: "#E50914",
/// image: /local/apps/netflix.png }`, `{ name: Max, source: HBO Max }`, or
/// `{ name: Xfinity, source: HDMI, script: script.tv_hdmi1 }` for the box's
/// input.
struct DashboardTVRemoteConfiguration: Decodable, Equatable {
    struct Device: Decodable, Equatable {
        let kind: TVRemoteDeviceKind
        /// The integration's `remote.*` entity.
        let remote: String
        /// The TV's `media_player.*`, which gives Samsung a real play/pause
        /// toggle.
        var mediaPlayer: String?
        /// The panel's label; defaults to the kind's name.
        var name: String?
        /// A `script.*` the power key runs instead of sending the kind's
        /// power command, e.g. one that blasts IR to turn on a TV whose
        /// network remote is asleep while it's off.
        var power: String?
        /// Saved spoken commands for a box that takes them, offered by its
        /// favorites key: `{ name: ESPN, say: "watch ESPN" }`.
        var favorites: [VoiceFavorite]?
        /// For the TV: apps to open on it, a page of tiles beside the box's
        /// keys. Needs `mediaPlayer`, which opens them.
        var apps: [TVApp]?

        var displayName: String { name ?? kind.displayName }

        /// The box remote's menu key, which the real remote labels with the
        /// brand: just "Menu" once the panel has a name of its own.
        var menuKeyLabel: String { name == nil ? kind.displayName : "Menu" }
    }

    /// An app on the TV's apps page, opened through its media player's
    /// `select_source`. A source that's an input (`HDMI`) switches to it
    /// instead, e.g. to the box. Samsung's generic `HDMI` source steps to the
    /// next port, so to pick one a tile can run a `script` (say, one that
    /// sends the TV's IR code for that port) or send a `key` like
    /// `KEY_HDMI2`, which some TVs ignore.
    struct TVApp: Decodable, Equatable, Identifiable {
        /// The tile's label, and what Siri and the Lock Screen call it.
        let name: String
        /// The app's name in the TV's `source_list`; defaults to `name`.
        var source: String?
        /// A key to send the TV's remote instead of selecting `source`,
        /// e.g. `KEY_HDMI2`. Wins over `source`, which can stay for builds
        /// that predate keys.
        var key: String?
        /// A `script.*` to run instead, e.g. one that sends the TV's IR code
        /// for one HDMI port. Wins over `key` and `source`, which can stay
        /// for builds that predate scripts.
        var script: String?
        /// The TV's own ID for the app (a Tizen app ID on Samsung), opened
        /// with `media_player.play_media` type `app`. Wins over `key` and
        /// `source`, which can stay for builds that predate it.
        var appId: String?
        /// The tile's brand colour, `#RRGGBB`.
        var color: String?
        /// A logo for the tile, a Home Assistant path like
        /// `/local/apps/netflix.png`. Without one the tile shows the name.
        var image: String?

        var id: String { name }

        /// `#RRGGBB`, the one form the tile's colour takes.
        static func isHexColor(_ hex: String) -> Bool {
            hex.count == 7 && hex.hasPrefix("#") && UInt32(hex.dropFirst(), radix: 16) != nil
        }

        /// Its symbol where there's no room for the logo, e.g. on the Lock
        /// Screen: a TV for an input, else a play button.
        func systemImage(on kind: TVRemoteDeviceKind) -> String {
            opensInput(on: kind) ? "tv.inset.filled" : "play.tv"
        }

        /// Whether it switches to an input (the box) rather than an app.
        func opensInput(on kind: TVRemoteDeviceKind) -> Bool {
            if let tvKey { return kind.isInputKey(tvKey) }
            return tvSource.map(kind.isInput) ?? false
        }

        /// The script it runs, if it's a script.
        var tvScript: String? {
            let script = (self.script ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return script.isEmpty ? nil : script
        }

        /// The app ID it opens, if it has one.
        var tvAppId: String? {
            let id = (self.appId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return id.isEmpty ? nil : id
        }

        /// The key it sends, if it's a key.
        var tvKey: String? {
            let key = (self.key ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            return key.isEmpty ? nil : key
        }

        /// The source it selects.
        var tvSource: String? {
            let source = (self.source ?? name).trimmingCharacters(in: .whitespacesAndNewlines)
            return source.isEmpty ? nil : source
        }
    }

    /// A command you'd otherwise say, saved under a short name.
    struct VoiceFavorite: Decodable, Equatable, Identifiable {
        let name: String
        /// Sent as if spoken into the voice remote.
        let say: String
        /// An SF Symbol beside the name in the menu.
        var icon: String?

        var id: String { name }
    }

    /// A key on the page's pinned Lock Screen activity: `open` for the page
    /// itself, or a side and key, e.g. `box.playPause`.
    enum LockScreenKey: Equatable {
        case open
        case key(TVRemoteKey, TVRemoteSide)
        /// `app.Netflix`: one of the TV's apps, by name.
        case app(String)

        init?(_ name: String) {
            if name == "open" {
                self = .open
                return
            }
            if name.hasPrefix("app.") {
                let app = String(name.dropFirst(4))
                guard !app.isEmpty else { return nil }
                self = .app(app)
                return
            }
            let parts = name.split(separator: ".", maxSplits: 1).map(String.init)
            guard parts.count == 2, let side = TVRemoteSide(rawValue: parts[0]),
                  let key = TVRemoteKey(name: parts[1]) else { return nil }
            self = .key(key, side)
        }
    }

    let title: String?
    var tv: Device?
    var box: Device?
    /// TV source labels known to show this box, including renamed HDMI inputs.
    var boxSources: [String]?
    /// The keys the page's pinned Lock Screen activity shows, in order. Nil
    /// means the TV's power, volume and mute and the box's play/pause.
    var lockScreen: [String]?

    enum CodingKeys: String, CodingKey {
        case title, tv, box, lockScreen
        case boxSources = "box_sources"
    }

    init(title: String? = nil, tv: Device? = nil, box: Device? = nil, lockScreen: [String]? = nil, boxSources: [String]? = nil) {
        self.title = title
        self.tv = tv
        self.box = box
        self.lockScreen = lockScreen
        self.boxSources = boxSources
    }

    func device(_ side: TVRemoteSide) -> Device? {
        side == .tv ? tv : box
    }

    /// Whether the box takes spoken commands: an Xfinity box does, through
    /// its integration's `send_text`.
    var boxTakesVoice: Bool { box?.kind == .xfinity }

    /// The saved commands the favorites key offers; none for a box that
    /// can't take them.
    var voiceFavorites: [VoiceFavorite] {
        boxTakesVoice ? (box?.favorites ?? []).filter { !$0.name.isEmpty && !$0.say.isEmpty } : []
    }

    /// A spoken command for the box, sent as the words themselves.
    func voiceActions(_ text: String) -> [TVRemoteAction] {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard boxTakesVoice, let box, !text.isEmpty else { return [] }
        return [.sendText(remote: box.remote, text: text)]
    }

    /// Whether the TV is certainly off, from its media player's state. Not
    /// when it's unavailable or there's no media player: then the keys
    /// stay usable, since it may well be on.
    func tvIsOff(mediaPlayerState state: String?) -> Bool {
        tv?.mediaPlayer != nil && ["off", "standby"].contains(state)
    }

    /// Only disable the box for a positively recognized TV app. Unknown or
    /// renamed sources stay usable, and explicit box sources always win.
    func runningApp(source: String?, sourceList: [String]) -> String? {
        guard let tv, let raw = source else { return nil }
        let source = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        func matches(_ other: String) -> Bool {
            source.caseInsensitiveCompare(other.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
        }
        guard !source.isEmpty, sourceList.contains(where: matches),
              !(boxSources ?? []).contains(where: matches),
              !tv.kind.isInput(source), tv.kind.isKnownApp(source) else { return nil }
        return source
    }

    func boxDisabledReason(tvIsOff: Bool, runningApp: String?) -> String? {
        guard box != nil else { return nil }
        if tvIsOff { return "TV is off" }
        if let runningApp { return "TV is showing \(runningApp)" }
        return nil
    }

    /// The TV's apps, in order; none without a media player to open them.
    var tvApps: [TVApp] {
        guard let tv, tv.mediaPlayer != nil else { return [] }
        return (tv.apps ?? []).filter { !$0.name.isEmpty && $0.tvSource != nil }
    }

    /// The app named `name`.
    func tvApp(named name: String) -> TVApp? {
        tvApps.first { $0.name == name }
    }

    func appActions(_ app: TVApp) -> [TVRemoteAction] {
        guard let tv, let mediaPlayer = tv.mediaPlayer else { return [] }
        if let script = app.tvScript {
            return [.openAppScript(mediaPlayer: mediaPlayer, script: script, powerScript: tv.power)]
        }
        if let appId = app.tvAppId {
            return [.openAppId(mediaPlayer: mediaPlayer, appId: appId, powerScript: tv.power)]
        }
        if let key = app.tvKey {
            return [.openAppKey(mediaPlayer: mediaPlayer, remote: tv.remote, key: key, powerScript: tv.power)]
        }
        guard let source = app.tvSource else { return [] }
        return [.openApp(mediaPlayer: mediaPlayer, source: source, powerScript: tv.power)]
    }

    /// Whether the TV's media player `source` is the box: one of
    /// `box_sources`, or any input, which Samsung reports every HDMI port
    /// as (`TV/HDMI`) unless it has a name of its own.
    func tvIsOnBox(source: String?) -> Bool {
        guard box != nil, let tv, let source = source?.trimmingCharacters(in: .whitespacesAndNewlines),
              !source.isEmpty else { return false }
        return (boxSources ?? []).contains { $0.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(source) == .orderedSame }
            || tv.kind.isInput(source)
    }

    /// The app for what the TV is showing, from its media player's `source`:
    /// the app whose source it is, or, on the box, the app that's an input.
    func currentTVApp(source: String?) -> TVApp? {
        guard let tv, let source = source?.trimmingCharacters(in: .whitespacesAndNewlines), !source.isEmpty else { return nil }
        let apps = tvApps
        if let app = apps.first(where: { $0.tvSource?.caseInsensitiveCompare(source) == .orderedSame }) {
            return app
        }
        guard tvIsOnBox(source: source) || tv.kind.isInput(source) else { return nil }
        return apps.first { $0.opensInput(on: tv.kind) }
    }

    func actions(for key: TVRemoteKey, on side: TVRemoteSide) -> [TVRemoteAction] {
        guard let device = device(side) else { return [] }
        if key == .power, let power = device.power {
            return [.runScript(script: power)]
        }
        if let command = key.command(on: device.kind) {
            return [.send(remote: device.remote, command: command)]
        }
        guard key == .playPause else { return [] }
        if let mediaPlayer = device.mediaPlayer {
            return [.mediaPlayPause(mediaPlayer: mediaPlayer)]
        }
        return [.samsungPlayPause(remote: device.remote)]
    }

    func digitActions(_ digit: Int, on side: TVRemoteSide) -> [TVRemoteAction] {
        guard (0...9).contains(digit), let device = device(side) else { return [] }
        return [.send(remote: device.remote, command: TVRemoteKey.digit(digit, on: device.kind))]
    }

    /// Thrown as `DashboardConfigurationError`s by the card validator.
    func validate(cardType: String) throws {
        guard tv != nil || box != nil else {
            throw DashboardConfigurationError.tvRemoteNeedsADevice(cardType: cardType)
        }
        if let tv, let apps = tv.apps, !apps.isEmpty {
            guard tv.mediaPlayer != nil else {
                throw DashboardConfigurationError.tvAppsNeedAMediaPlayer(cardType: cardType)
            }
            if let app = apps.first(where: { app in app.color.map { !TVApp.isHexColor($0) } ?? false }) {
                throw DashboardConfigurationError.tvAppColor(app.name, cardType: cardType)
            }
        }
        for name in lockScreen ?? [] {
            switch LockScreenKey(name) {
            case .open: continue
            case .key(_, let side) where device(side) != nil: continue
            case .app(let app) where tvApp(named: app) != nil: continue
            default: throw DashboardConfigurationError.unknownLockScreenKey(name, cardType: cardType)
            }
        }
    }
}

/// The arrows and center button of a remote's pad.
enum RemoteDirection: CaseIterable {
    case up, down, left, right, ok

    var systemImage: String {
        switch self {
        case .up: return "chevron.up"
        case .down: return "chevron.down"
        case .left: return "chevron.left"
        case .right: return "chevron.right"
        case .ok: return "circle"
        }
    }

    var label: String {
        switch self {
        case .up: return "Up"
        case .down: return "Down"
        case .left: return "Left"
        case .right: return "Right"
        case .ok: return "OK"
        }
    }
}
