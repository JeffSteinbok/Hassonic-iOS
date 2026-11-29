import Foundation

/// A first dashboard written from what's on someone's Home Assistant, so a new
/// user starts from their own lights and thermostats rather than a blank file.
/// It's plain YAML in the format docs/dashboard/README.md describes: they copy or
/// share it, save it to their `www` folder, and edit from there.
///
/// What goes in:
/// - **Home** page: a thermostat for each `climate.*` (with the outside
///   temperature from the first `weather.*`), then every `light.*` and
///   `cover.*`.
/// - **Security** page: each `alarm_control_panel.*`, and an LLM Vision
///   timeline when LLM Vision is installed.
/// - **People** page, when there's a `person.*`.
/// - **Music**: each Spotify account `media_player` with the other speakers
///   under it. Without one, the speakers are listed in a commented-out block
///   to fill in.
/// - Cameras have no card of their own; they're listed in a comment saying so.
///
/// Unavailable entities are left out: they're usually leftovers.
struct StarterConfig: Equatable {
    struct Counts: Equatable {
        var lights = 0
        var thermostats = 0
        var covers = 0
        var alarms = 0
        var people = 0
        var musicAccounts = 0
        var speakers = 0
        var cameras = 0
    }

    let yaml: String
    let counts: Counts

    /// What it found, for the screen: "12 lights, 2 thermostats, …".
    var summary: String {
        let parts: [(Int, String, String)] = [
            (counts.lights, "light", "lights"),
            (counts.thermostats, "thermostat", "thermostats"),
            (counts.covers, "cover", "covers"),
            (counts.alarms, "alarm", "alarms"),
            (counts.people, "person", "people"),
            (counts.musicAccounts, "music account", "music accounts"),
            (counts.speakers, "speaker", "speakers"),
            (counts.cameras, "camera", "cameras"),
        ]
        let found = parts.filter { $0.0 > 0 }.map { "\($0.0) \($0.0 == 1 ? $0.1 : $0.2)" }
        return found.isEmpty ? "Nothing to add yet." : found.joined(separator: ", ")
    }

    static func make(from entities: [HAEntityState], fileName: String, now: Date = Date()) -> StarterConfig {
        let usable = entities
            .filter { $0.state != "unavailable" }
            .sorted {
                let order = $0.friendlyName.localizedStandardCompare($1.friendlyName)
                return order == .orderedSame ? $0.entityId < $1.entityId : order == .orderedAscending
            }
        func domain(_ name: String) -> [HAEntityState] {
            usable.filter { $0.entityId.hasPrefix(name + ".") }
        }

        let lights = domain("light")
        let climates = domain("climate")
        let covers = domain("cover")
        let alarms = domain("alarm_control_panel")
        let people = domain("person")
        let cameras = domain("camera")
        let weather = domain("weather").first
        let hasLLMVision = entities.contains { $0.entityId.hasPrefix("calendar.llm_vision") }
        let mediaPlayers = domain("media_player")
        let accounts = mediaPlayers.filter(isMusicAccount)
        let speakers = mediaPlayers.filter { !isMusicAccount($0) && !isTV($0) }

        var counts = Counts()
        counts.lights = lights.count
        counts.thermostats = climates.count
        counts.covers = covers.count
        counts.alarms = alarms.count
        counts.people = people.count
        counts.musicAccounts = accounts.count
        counts.speakers = speakers.count
        counts.cameras = cameras.count

        var out: [String] = []
        let day = now.formatted(.iso8601.year().month().day())
        out += [
            "# A starter dashboard for \(AppIdentity.name), made from your Home Assistant on \(day).",
            "# Save it as /config/www/\(fileName) on Home Assistant, which serves it",
            "# at /local/\(fileName), then pull down in the app.",
        ]
        let folder = (fileName as NSString).deletingLastPathComponent
        if !folder.isEmpty {
            out += [
                "# Room pictures and TV app logos go beside it, in /config/www/\(folder)/rooms/",
                "# and /config/www/\(folder)/apps/, written /local/\(folder)/rooms/<file> here.",
            ]
        }
        out += [
            "# Reorder, rename and remove anything; every option is in",
            "# \(AppIdentity.configurationGuideURL.absoluteString)",
            "",
            "version: 1",
            "",
            "pages:",
        ]

        var homeSections: [[String]] = []
        if !climates.isEmpty {
            homeSections.append(section("Climate", climates.map { climate in
                var card = ["- type: thermostat", "  entity: \(climate.entityId)"]
                if let weather { card.append("  outside: \(weather.entityId)") }
                return card
            }))
        }
        if !lights.isEmpty {
            homeSections.append(section("Lights", lights.map { ["- type: light", "  entity: \($0.entityId)"] }))
        }
        if !covers.isEmpty {
            homeSections.append(section("Covers", covers.map { ["- type: cover", "  entity: \($0.entityId)"] }))
        }
        if !homeSections.isEmpty {
            out += page(id: "home", title: "Home", icon: "house.fill", sections: homeSections)
        }

        var securityCards = alarms.map { ["- type: alarm", "  entity: \($0.entityId)"] }
        if hasLLMVision {
            securityCards.append(["- type: llm_vision_timeline", "  title: Camera Events"])
        }
        if !securityCards.isEmpty {
            out += page(id: "security", title: "Security", icon: "shield.fill", sections: [section(nil, securityCards)])
        }

        // A People page needs nothing listed: it shows every person. It's also
        // the page of last resort, since a dashboard needs at least one.
        if !people.isEmpty || (homeSections.isEmpty && securityCards.isEmpty) {
            out += page(id: "people", title: "People", icon: "person.2.fill", sections: [section(nil, [["- type: people"]])])
        }

        if !cameras.isEmpty {
            out += [
                "",
                "# Cameras found: \(cameras.map(\.entityId).joined(separator: ", ")).",
                "# \(AppIdentity.name) has no camera card. With LLM Vision (HACS) analysing them,",
                "# an llm_vision_timeline card shows what they saw.",
            ]
        }

        out += musicBlock(accounts: accounts, speakers: speakers)
        return StarterConfig(yaml: out.joined(separator: "\n") + "\n", counts: counts)
    }

    // MARK: - Music

    /// A music service's account, whose `source_list` names the speakers it
    /// can play on. Spotify is the one the app is tested with.
    static func isMusicAccount(_ entity: HAEntityState) -> Bool {
        entity.entityId.hasPrefix("media_player.spotify") || entity.friendlyName.lowercased().hasPrefix("spotify")
    }

    private static func isTV(_ entity: HAEntityState) -> Bool {
        if case .string("tv")? = entity.attributes["device_class"] { return true }
        return false
    }

    private static func musicBlock(accounts: [HAEntityState], speakers: [HAEntityState]) -> [String] {
        guard !accounts.isEmpty || !speakers.isEmpty else { return [] }
        if accounts.isEmpty {
            // Nothing to play from, so a live block would only fail to load.
            var out = [
                "",
                "# Speakers found. To use the Music tab, uncomment this and name the",
                "# media_player of your music account (Spotify is the one tested),",
                "# the one whose source_list lists these speakers.",
                "# media:",
                "#   accounts:",
                "#     - id: me",
                "#       displayName: Me",
                "#       entityId: media_player.your_music_account",
                "#       speakers:",
            ]
            for speaker in speakers {
                out += speakerLines(speaker, sourceName: nil).map { "# " + $0 }
            }
            return out
        }

        var out = [
            "",
            "media:",
            "  provider:",
            "    name: Spotify",
            "    urlScheme: \"spotify:\"",
            "  accounts:",
        ]
        var usedIDs: Set<String> = []
        for account in accounts {
            var id = slug(account.entityId.split(separator: ".").last.map(String.init) ?? "account")
            if id.hasPrefix("spotify_") { id.removeFirst("spotify_".count) }
            if id.isEmpty || id == "spotify" { id = "me" }
            let base = id
            var n = 2
            while !usedIDs.insert(id).inserted { id = "\(base)_\(n)"; n += 1 }

            var name = account.friendlyName
            if name.lowercased().hasPrefix("spotify") {
                name = String(name.dropFirst("spotify".count)).trimmingCharacters(in: .whitespaces.union(.punctuationCharacters))
            }
            if name.isEmpty { name = "Me" }

            var sources: [String] = []
            if case .array(let list)? = account.attributes["source_list"] {
                sources = list.compactMap { if case .string(let name) = $0 { return name } else { return nil } }
            }
            out += [
                "    - id: \(id)",
                "      displayName: \(quoted(name))",
                "      entityId: \(account.entityId)",
            ]
            if speakers.isEmpty {
                out.append("      speakers: []")
            } else {
                out.append("      speakers:")
                for speaker in speakers {
                    let source = sources.first { $0.caseInsensitiveCompare(speaker.friendlyName) == .orderedSame }
                    out += speakerLines(speaker, sourceName: source)
                }
            }
        }
        return out
    }

    /// Indented for `media.accounts[].speakers`.
    private static func speakerLines(_ speaker: HAEntityState, sourceName: String?) -> [String] {
        var lines = [
            "        - entityId: \(speaker.entityId)",
            "          displayName: \(quoted(speaker.friendlyName))",
            "          icon: hifispeaker",
        ]
        if let sourceName { lines.append("          sourceName: \(quoted(sourceName))") }
        return lines
    }

    // MARK: - YAML

    private static func page(id: String, title: String, icon: String, sections: [[String]]) -> [String] {
        ["  - id: \(id)", "    title: \(title)", "    system_icon: \(icon)", "    sections:"]
            + sections.flatMap { $0 }
    }

    /// One section, its cards indented under it. Each card is its lines, the
    /// first starting `- `.
    private static func section(_ title: String?, _ cards: [[String]]) -> [String] {
        var lines: [String] = []
        if let title {
            lines += ["      - title: \(title)", "        cards:"]
        } else {
            lines += ["      - cards:"]
        }
        lines += cards.flatMap { $0.map { "          " + $0 } }
        return lines
    }

    /// Always double-quoted, so a name like `Kitchen: Main` or `yes` stays a string.
    static func quoted(_ value: String) -> String {
        let escaped = value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: " ")
        return "\"\(escaped)\""
    }

    private static func slug(_ value: String) -> String {
        String(value.lowercased().map { $0.isLetter || $0.isNumber ? $0 : "_" })
    }
}
