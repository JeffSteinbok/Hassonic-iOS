import Foundation

/// A made-up household that runs without Home Assistant: "Try the demo" on
/// the welcome screen (for App Review and the curious), and the README and
/// website screenshots. Nothing in it is anyone's real home, and nothing
/// goes over the network: entities, history, camera events, recents and the
/// music library are files, and service calls change the entities in memory
/// (DemoServices).
///
/// The files, in `directory`:
/// - `demo-config.yaml`: the dashboard, with `{{DEMO}}` for the folder.
/// - `demo-entities.json`: the entity states to show, as Home Assistant
///   sends them.
/// - `demo-recents.json`: the Music tab's Recents, as `RecentMusicItem`s.
/// - `demo-history.json`: `{ "person.x": [states…] }`, what the People
///   card's history sheet reads.
/// - `demo-timeline.json`: LLM Vision's `{ "events": [...] }`, what the
///   Security timeline shows; key frames are file URLs.
/// - `demo-browse.json`: `{ "<content id>": node }`, the Browse library.
///
/// The app bundles them as `Household` (Demo/Household, written by
/// scripts/demo_household.py), timed as if it were `reference`; reading them
/// moves every timestamp by however long ago that was, so "Arrived 40 min
/// ago" stays true. Debug simulator builds can instead point HASSONIC_DEMO at
/// a folder scripts/screenshots.py wrote, timed for now, with the dashboard
/// as the usual debug override.
enum DemoMode {
    /// What the bundled files were written as of: 2001-01-01 12:00 UTC.
    static let reference = Date(timeIntervalSinceReferenceDate: 12 * 3600)

    private static let activeKey = "hassonic.demo.active"

    /// The demo the person started, which lasts until they exit it, across
    /// launches.
    static var isStarted: Bool {
        get { UserDefaults.standard.bool(forKey: activeKey) }
        set { UserDefaults.standard.set(newValue, forKey: activeKey) }
    }

    /// Posted when the demo starts or ends, for the app to switch over.
    static let didChange = Notification.Name("hassonic.demo.didChange")

    /// Try the Demo.
    static func start() {
        isStarted = true
        NotificationCenter.default.post(name: didChange, object: nil)
    }

    /// Exit Demo.
    static func stop() {
        isStarted = false
        NotificationCenter.default.post(name: didChange, object: nil)
    }

    /// What the demo's content IDs are called, from Browse and Recents, so
    /// playing a favorite shows its name.
    static func titles() -> [String: String] {
        var titles: [String: String] = [:]
        if let data = data("demo-browse.json"),
           let all = try? decoder.decode([String: HABrowseMediaNode].self, from: data) {
            for node in all.values {
                for child in node.children ?? [] {
                    if let id = child.mediaContentId, let title = child.title { titles[id] = title }
                }
            }
        }
        for item in recents() ?? [] { titles[item.contentId] = item.title }
        return titles
    }

    /// Either kind: started, or a screenshot run.
    static var isActive: Bool { directory != nil }

    static var bundledDirectory: URL? {
        Bundle.main.url(forResource: "Household", withExtension: nil)
    }

    static var directory: URL? {
        if let folder = screenshotDirectory { return folder }
        return isStarted ? bundledDirectory : nil
    }

    /// HASSONIC_DEMO, from scripts/screenshots.py. Debug simulator builds only.
    static var screenshotDirectory: URL? {
        environment("HASSONIC_DEMO").map { URL(fileURLWithPath: $0, isDirectory: true) }
    }

    /// The screenshot hooks below read the launch environment, which only a
    /// Debug simulator build listens to.
    private static func environment(_ key: String) -> String? {
        #if DEBUG && targetEnvironment(simulator)
        return ProcessInfo.processInfo.environment[key]
        #else
        return nil
        #endif
    }

    /// One of the files, ready to decode: `{{DEMO}}` filled in with the
    /// folder, and for the bundled household, timestamps moved to now.
    static func text(_ name: String, now: Date = Date()) -> String? {
        guard let directory,
              let raw = try? String(contentsOf: directory.appendingPathComponent(name), encoding: .utf8) else { return nil }
        let filled = fill(raw, directory: directory)
        return directory == screenshotDirectory ? filled : shiftingTimestamps(in: filled, by: now.timeIntervalSince(reference))
    }

    private static func data(_ name: String) -> Data? {
        text(name).map { Data($0.utf8) }
    }

    /// `{{DEMO}}` is the folder's file URL, without the trailing slash.
    static func fill(_ text: String, directory: URL) -> String {
        var folder = directory.absoluteString
        while folder.hasSuffix("/") { folder.removeLast() }
        return text.replacingOccurrences(of: "{{DEMO}}", with: folder)
    }

    /// Every ISO-8601 timestamp in `text`, moved by `interval` and written
    /// back in UTC.
    static func shiftingTimestamps(in text: String, by interval: TimeInterval) -> String {
        let pattern = #"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?(Z|[+-]\d{2}:\d{2})"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return text }
        let source = text as NSString
        var result = ""
        var last = 0
        for match in regex.matches(in: text, range: NSRange(location: 0, length: source.length)) {
            result += source.substring(with: NSRange(location: last, length: match.range.location - last))
            let stamp = source.substring(with: match.range)
            if let date = HATimestamp.parse(stamp) {
                result += utc.string(from: date.addingTimeInterval(interval))
            } else {
                result += stamp
            }
            last = match.range.location + match.range.length
        }
        result += source.substring(from: last)
        return result
    }

    private static let utc: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    /// The demo dashboard: the started demo's own; a screenshot run's comes
    /// in as the debug override instead.
    static func configurationYAML() -> String? {
        guard screenshotDirectory == nil else { return nil }
        return text("demo-config.yaml")
    }

    /// HASSONIC_DEMO_NO_DASHBOARD: Home Assistant answers 404 for the
    /// dashboard file, for the No Dashboard screen. Leave out the override.
    static var isDashboardMissing: Bool {
        environment("HASSONIC_DEMO_NO_DASHBOARD") != nil
    }

    /// HASSONIC_OPEN_HISTORY: a `person.*` whose history sheet opens with
    /// the People card.
    static var openHistoryFor: String? {
        environment("HASSONIC_OPEN_HISTORY")
    }

    /// HASSONIC_OPEN_SHEET: a sheet to open for a screenshot. `room-music`
    /// is a room's Play Music sheet; `play-on` the Music tab's Play On sheet
    /// as it asks when there's no speaker to play on; `browse` Browse;
    /// `play-something-else` the Music tab's start page, opened while
    /// playing; `starter` the starter dashboard, from the No Dashboard screen.
    static var openSheet: String? {
        environment("HASSONIC_OPEN_SHEET")
    }

    /// HASSONIC_BROWSE_AT: a folder id in `demo-browse.json` for Browse to
    /// open at instead of the top.
    static var browseStart: String? {
        environment("HASSONIC_BROWSE_AT")
    }

    /// `demo-browse.json`: `{ "<content id>": node }`, the top under "".
    static func browse(_ contentId: String?) -> HABrowseMediaResult? {
        guard let data = data("demo-browse.json"),
              let all = try? decoder.decode([String: HABrowseMediaNode].self, from: data) else { return nil }
        return HABrowseMediaResult(success: true, result: all[contentId ?? ""], error: nil)
    }

    /// HASSONIC_DEMO_START_VOLUME: a zone whose just-started volume strip
    /// shows on the Now Playing card, and stays.
    static var startVolumeZone: String? {
        environment("HASSONIC_DEMO_START_VOLUME")
    }

    /// HASSONIC_DEMO_OPEN_APP: a TV app tile to tap once the remote shows,
    /// for the switching screenshots.
    static var openTVApp: String? {
        environment("HASSONIC_DEMO_OPEN_APP")
    }

    /// HASSONIC_DEMO_TV_REPORTS: `<source>@<seconds>`, what the TV reports
    /// that long after the tap, e.g. `Shows@3` for the app landing or
    /// `Movies@3` for it staying put. Unset, it reports nothing.
    static var tvReport: (source: String, after: Double)? {
        guard let value = environment("HASSONIC_DEMO_TV_REPORTS"),
              let at = value.lastIndex(of: "@"), let after = Double(value[value.index(after: at)...]) else { return nil }
        return (String(value[..<at]), after)
    }

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()

    static func entities() -> [HAEntityState]? {
        guard let data = data("demo-entities.json") else { return nil }
        return try? decoder.decode([HAEntityState].self, from: data)
    }

    /// `demo-recents.json`: the Music tab's Recents row.
    static func recents() -> [RecentMusicItem]? {
        guard let data = data("demo-recents.json") else { return nil }
        return try? JSONDecoder().decode([RecentMusicItem].self, from: data)
    }

    /// `demo-timeline.json`: the Security timeline's events, newest first.
    static func timeline() -> [LLMVisionEvent]? {
        guard let data = data("demo-timeline.json"),
              let response = try? decoder.decode(LLMVisionTimelineResponse.self, from: data) else { return nil }
        return response.events.sorted { ($0.startDate ?? .distantPast) > ($1.startDate ?? .distantPast) }
    }

    /// HASSONIC_OPEN_EVENT: an LLM Vision event uid whose detail opens with
    /// the Security timeline.
    static var openEvent: String? {
        environment("HASSONIC_OPEN_EVENT")
    }

    static func history(for entityId: String) -> [HAEntityState]? {
        guard let data = data("demo-history.json"),
              let all = try? decoder.decode([String: [HAEntityState]].self, from: data) else { return nil }
        return all[entityId] ?? []
    }
}
