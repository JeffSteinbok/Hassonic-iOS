import Foundation

/// An app tile that's been tapped, from the tap until Home Assistant reports
/// the TV on it. Switching can take a while (waking the TV with its IR
/// power script, an HDMI script, an app launching), so the tile shows a
/// spinner meanwhile, and the tile that was lit stays lit until the switch
/// lands rather than flickering through whatever the TV reports on the way.
///
/// It settles when the TV shows the app (its `source` or `app_id`), when the
/// TV turns off, or at the deadline. What a Samsung reports is often stale or
/// wrong (apps it doesn't know, or doesn't report, show as `TV/HDMI`), so a
/// deadline with no confirmation just clears the spinner. Only when a fresh
/// report still shows the app the TV was on does the tile say "Didn't
/// switch", for a few seconds. A tap on another tile retargets it.
struct TVAppSwitch: Equatable {
    /// How long a switch may take with the TV already on.
    static let timeout: TimeInterval = 15
    /// With the TV off: it has up to 20 s to wake, 2 s to settle, then the
    /// app's own launch.
    static let wakeTimeout: TimeInterval = 40
    /// When the TV already showed the app at the tap: a moment for anything
    /// to change, then it counts as there.
    static let alreadyThereTimeout: TimeInterval = 4
    /// How long "Didn't switch" stays on the tile.
    static let failedHintDuration: TimeInterval = 5

    /// What the TV's media player reports.
    struct TVState: Equatable {
        var source: String?
        var appId: String?
        var isOff: Bool
        /// The media player's `last_updated`: moves with every report that
        /// changes anything.
        var updated: String?

        init(source: String? = nil, appId: String? = nil, isOff: Bool = false, updated: String? = nil) {
            self.source = source.flatMap(Self.clean)
            self.appId = appId.flatMap(Self.clean)
            self.isOff = isOff
            self.updated = updated
        }

        private static func clean(_ value: String) -> String? {
            let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
            return value.isEmpty ? nil : value
        }
    }

    struct Pending: Equatable {
        /// The tile's id.
        let app: String
        let deadline: Date
        /// The TV was off at the first tap, so it had to wake.
        let tvWasOff: Bool
        /// The TV has reported itself on since the first tap.
        var sawOn: Bool
        /// What the TV showed at the first tap.
        let from: TVState
        /// The tile lit at the first tap, kept lit until the switch lands.
        let fromCurrent: String?
        /// The TV already showed the app at this tap.
        let matchedAtTap: Bool
        /// Home Assistant has reported the TV since the first tap.
        var sawFreshReport: Bool
    }

    struct Failed: Equatable {
        let app: String
        let until: Date
    }

    /// How a switch settled.
    enum Outcome: Equatable {
        /// The TV shows it.
        case confirmed(String)
        /// The TV turned off, or the tile's gone.
        case cancelled(String)
        /// No word either way by the deadline: cleared quietly.
        case expired(String)
        /// By the deadline, a fresh report still showed the app the TV was
        /// on: "Didn't switch".
        case timedOut(String)
    }

    private(set) var pending: Pending?
    private(set) var failed: Failed?

    init() {}

    /// The app tile tapped: the switch to it starts, replacing any other.
    mutating func tap(_ app: DashboardTVRemoteConfiguration.TVApp,
                      in configuration: DashboardTVRemoteConfiguration,
                      tv: TVState, now: Date = .now) {
        failed = nil
        let matched = !tv.isOff && configuration.tvShows(app, source: tv.source, appId: tv.appId)
        // A retarget keeps the first tap's starting point: that's still the
        // last state confirmed.
        let first = pending
        let tvWasOff = first?.tvWasOff ?? tv.isOff
        let wait = matched ? Self.alreadyThereTimeout : tvWasOff ? Self.wakeTimeout : Self.timeout
        pending = Pending(
            app: app.id,
            deadline: now + wait,
            tvWasOff: tvWasOff,
            sawOn: (first?.sawOn ?? false) || !tv.isOff,
            from: first?.from ?? tv,
            fromCurrent: first.map(\.fromCurrent) ?? (tv.isOff ? nil : configuration.currentTVApp(source: tv.source)?.id),
            matchedAtTap: matched,
            sawFreshReport: first?.sawFreshReport ?? false
        )
    }

    /// Home Assistant reported the TV, or time passed: settles the switch if
    /// it's done, and drops an old "Didn't switch".
    @discardableResult
    mutating func observe(_ tv: TVState, in configuration: DashboardTVRemoteConfiguration,
                          now: Date = .now) -> Outcome? {
        if let failed, now >= failed.until { self.failed = nil }
        guard var pending else { return nil }
        if tv != pending.from { pending.sawFreshReport = true }
        self.pending = pending
        let app = configuration.tvApps.first { $0.id == pending.app }
        guard let app else {
            self.pending = nil
            return .cancelled(pending.app)
        }
        if tv.isOff {
            // Turned off since being seen on: nothing's coming.
            if pending.sawOn {
                self.pending = nil
                return .cancelled(app.id)
            }
        } else {
            pending.sawOn = true
            self.pending = pending
            if Self.landed(app, pending: pending, tv: tv, in: configuration) {
                self.pending = nil
                return .confirmed(app.id)
            }
        }
        guard now >= pending.deadline else { return nil }
        self.pending = nil
        // Already on it at the tap and still is: nothing to switch.
        if pending.matchedAtTap, !tv.isOff, configuration.tvShows(app, source: tv.source, appId: tv.appId) {
            return .confirmed(app.id)
        }
        guard Self.stayedPut(pending: pending, tv: tv, in: configuration) else { return .expired(app.id) }
        failed = Failed(app: app.id, until: now + Self.failedHintDuration)
        return .timedOut(app.id)
    }

    /// Whether the TV clearly stayed where it was: a fresh report since the
    /// tap still names the app it was on. An input doesn't count, since
    /// Samsung reports apps it can't name as `TV/HDMI` too.
    private static func stayedPut(pending: Pending, tv: TVState,
                                  in configuration: DashboardTVRemoteConfiguration) -> Bool {
        guard pending.sawFreshReport, !tv.isOff, !pending.from.isOff, let kind = configuration.tv?.kind,
              let source = tv.source, source == pending.from.source, !kind.isInput(source),
              !configuration.tvIsOnBox(source: source) else { return false }
        return tv.appId == pending.from.appId || tv.appId == nil || pending.from.appId == nil
    }

    /// Whether the TV now shows `app`. Already showing it at the tap counts
    /// only once something has changed.
    private static func landed(_ app: DashboardTVRemoteConfiguration.TVApp, pending: Pending,
                               tv: TVState, in configuration: DashboardTVRemoteConfiguration) -> Bool {
        let changed = tv.source != pending.from.source || tv.appId != pending.from.appId || pending.from.isOff
        if configuration.tvShows(app, source: tv.source, appId: tv.appId) {
            return !pending.matchedAtTap || changed
        }
        // The box's tile: the TV doesn't always report the input (it has
        // said TV/HDMI while an app ran, and app_id lags), so any move away
        // from what it showed counts, unless it's onto another tile's app.
        // Only with the TV on at the tap: waking, it reports its last app.
        guard let kind = configuration.tv?.kind, app.opensInput(on: kind), !pending.tvWasOff else { return false }
        let movedSource = tv.source != nil && tv.source != pending.from.source
        let movedAppId = tv.appId != nil && tv.appId != pending.from.appId
        guard movedSource || movedAppId else { return false }
        // Judged by what moved: a source stuck on the old app says nothing.
        let other = configuration.tvApps.first {
            $0.id != app.id && configuration.tvShows($0, source: movedSource ? tv.source : nil,
                                                     appId: movedAppId ? tv.appId : nil)
        }
        return other == nil
    }

    /// When to look again with no news from Home Assistant: the deadline, or
    /// when "Didn't switch" goes.
    var nextDeadline: Date? { pending?.deadline ?? failed?.until }

    /// The tile to light as on the TV: while switching, the one lit at the
    /// tap; otherwise `live`, what Home Assistant reports.
    func current(live: String?) -> String? {
        if let pending { return pending.fromCurrent }
        return live
    }

    func isPending(_ app: String) -> Bool { pending?.app == app }

    func didntSwitch(_ app: String) -> Bool { failed?.app == app }
}

extension DashboardTVRemoteConfiguration {
    /// Whether the TV's media player shows `app`: its source name or its app
    /// ID, either of which can be stale; for the box's tile, any of the
    /// box's sources.
    func tvShows(_ app: TVApp, source: String?, appId: String?) -> Bool {
        guard let tv else { return false }
        func same(_ a: String?, _ b: String?) -> Bool {
            guard let a = a?.trimmingCharacters(in: .whitespacesAndNewlines),
                  let b = b?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !a.isEmpty, !b.isEmpty else { return false }
            return a.caseInsensitiveCompare(b) == .orderedSame
        }
        if app.opensInput(on: tv.kind) {
            guard let source else { return false }
            return tvIsOnBox(source: source) || tv.kind.isInput(source)
        }
        return same(app.tvSource, source) || same(app.tvAppId, appId)
    }
}
