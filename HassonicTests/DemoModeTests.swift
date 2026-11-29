import XCTest
@testable import Hassonic

final class DemoModeTests: XCTestCase {
    // MARK: The bundled household

    private func bundled(_ name: String) throws -> String {
        let folder = try XCTUnwrap(DemoMode.bundledDirectory, "the app bundles Demo/Household")
        let raw = try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
        return DemoMode.shiftingTimestamps(in: DemoMode.fill(raw, directory: folder),
                                           by: Date().timeIntervalSince(DemoMode.reference))
    }

    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()

    func testTheBundledDashboardLoads() throws {
        let configuration = try AppConfigurationParser.parse(try bundled("demo-config.yaml"))
        XCTAssertEqual(configuration.dashboard.pages.filter { !$0.isRoom }.map(\.id), ["home", "remote", "security", "people"])
        XCTAssertFalse(configuration.media.accounts.isEmpty)
    }

    func testTheBundledDashboardHasNoThirdPartyLogos() throws {
        let yaml = try bundled("demo-config.yaml")
        XCTAssertFalse(yaml.contains("logoAsset"))
        XCTAssertFalse(yaml.contains("image: /local"), "a logo would be fetched from a server")
        for brand in ["Netflix", "Hulu", "HBO", "Prime Video", "Spotify"] {
            XCTAssertFalse(yaml.contains(brand), brand)
        }
        // What the screens show: the remotes' panels and menu key, and the
        // music provider, in plain words.
        let configuration = try AppConfigurationParser.parse(yaml)
        let remotes = configuration.dashboard.pages.flatMap(\.sections).flatMap(\.cards).compactMap { card -> DashboardTVRemoteConfiguration? in
            if case .tvRemote(let remote) = card { return remote }
            return nil
        }
        XCTAssertFalse(remotes.isEmpty)
        for remote in remotes {
            XCTAssertEqual(remote.tv?.displayName, "TV")
            XCTAssertEqual(remote.box?.displayName, "Cable box")
            XCTAssertEqual(remote.box?.menuKeyLabel, "Menu")
        }
        XCTAssertEqual(configuration.media.provider?.name, "Music service")
        XCTAssertNil(configuration.media.provider?.urlScheme)
    }

    func testTheMusicLibraryCarriesNoBrand() throws {
        for name in ["demo-browse.json", "demo-entities.json"] {
            let text = try bundled(name).replacingOccurrences(of: "spotify://", with: "").replacingOccurrences(of: "media_player.spotify", with: "")
            XCTAssertFalse(text.localizedCaseInsensitiveContains("spotify"), name)
        }
    }

    func testEveryBundledFileIsLocal() throws {
        let folder = try XCTUnwrap(DemoMode.bundledDirectory)
        for name in ["demo-config.yaml", "demo-entities.json", "demo-timeline.json", "demo-recents.json", "demo-browse.json"] {
            let text = try bundled(name)
            XCTAssertFalse(text.contains("{{DEMO}}"), name)
            XCTAssertFalse(text.contains("http://") || text.contains("https://"), "\(name) reaches for the network")
            // Each file URL it names is in the bundle.
            let regex = try NSRegularExpression(pattern: #"file://[^"\s]+\.png"#)
            for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                let url = try XCTUnwrap(URL(string: String(text[Range(match.range, in: text)!])))
                XCTAssertTrue(url.path.hasPrefix(folder.path), url.path)
                XCTAssertTrue(FileManager.default.fileExists(atPath: url.path), url.path)
            }
        }
    }

    func testTheBundledEntitiesAreTimedForNow() throws {
        let entities = try decoder.decode([HAEntityState].self, from: Data(try bundled("demo-entities.json").utf8))
        let riley = try XCTUnwrap(entities.first { $0.entityId == "person.riley" })
        let since = try XCTUnwrap(riley.lastChanged.flatMap(HATimestamp.parse))
        XCTAssertEqual(Date().timeIntervalSince(since), 40 * 60, accuracy: 60, "Riley left 40 minutes ago")
    }

    func testEveryEntityTheDashboardNamesExists() throws {
        let yaml = try bundled("demo-config.yaml")
        let entities = Set(try decoder.decode([HAEntityState].self, from: Data(try bundled("demo-entities.json").utf8)).map(\.entityId))
        // Entity IDs, not SF Symbol names like light.recessed.fill.
        let regex = try NSRegularExpression(pattern: #"\b(light|climate|cover|alarm_control_panel|media_player|remote|sensor)\.[a-z0-9_]+\b(?!\.)"#)
        let named = regex.matches(in: yaml, range: NSRange(yaml.startIndex..., in: yaml)).map { String(yaml[Range($0.range, in: yaml)!]) }
        XCTAssertFalse(named.isEmpty)
        for id in Set(named) { XCTAssertTrue(entities.contains(id), id) }
    }

    // MARK: Reading

    func testTimestampsMoveByTheInterval() {
        let text = #"{"a": "2001-01-01T11:20:00+00:00", "b": "2001-01-01T12:00:00.123456+00:00", "c": "not 2001"}"#
        let shifted = DemoMode.shiftingTimestamps(in: text, by: 86_400)
        XCTAssertEqual(shifted, #"{"a": "2001-01-02T11:20:00Z", "b": "2001-01-02T12:00:00Z", "c": "not 2001"}"#)
    }

    func testTheFolderFillsIn() {
        let folder = URL(fileURLWithPath: "/tmp/Household", isDirectory: true)
        XCTAssertEqual(DemoMode.fill("{{DEMO}}/album.png", directory: folder), "file:///tmp/Household/album.png")
    }
}

final class DemoServicesTests: XCTestCase {
    private let services = DemoServices(titles: ["demo:playlist:1": "Morning Coffee"])

    private func entity(_ id: String, _ state: String, _ attributes: [String: JSONValue] = [:]) -> HAEntityState {
        HAEntityState(entityId: id, state: state, attributes: attributes)
    }

    private func call(_ domain: String, _ service: String, _ id: String, _ data: String = "{}") throws -> DemoServices.Call {
        let json = #"{"id": 7, "type": "call_service", "domain": "\#(domain)", "service": "\#(service)", "target": {"entity_id": "\#(id)"}, "service_data": \#(data)}"#
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try decoder.decode(DemoServices.Call.self, from: Data(json.utf8))
    }

    private func apply(_ call: DemoServices.Call, _ entity: HAEntityState) -> HAEntityState? {
        services.apply(call, to: [entity]).first
    }

    func testLightsTurnOnAndOff() throws {
        let light = entity("light.porch", "on", ["brightness": .number(200)])
        XCTAssertEqual(apply(try call("light", "turn_off", "light.porch"), light)?.state, "off")
        XCTAssertEqual(apply(try call("light", "toggle", "light.porch"), light)?.state, "off")
        let dimmed = apply(try call("light", "turn_on", "light.porch", #"{"brightness_pct": 50}"#), entity("light.porch", "off"))
        XCTAssertEqual(dimmed?.state, "on")
        XCTAssertEqual(dimmed?.attributeDouble("brightness"), 128)
    }

    func testCoversMove() throws {
        let awning = entity("cover.awning", "open", ["current_position": .number(100)])
        XCTAssertEqual(apply(try call("cover", "close_cover", "cover.awning"), awning)?.state, "closed")
        let half = apply(try call("cover", "set_cover_position", "cover.awning", #"{"position": 50}"#), awning)
        XCTAssertEqual(half?.attributeDouble("current_position"), 50)
    }

    func testTheThermostatTakesSetpointsAndModes() throws {
        let thermostat = entity("climate.t", "heat_cool", ["target_temp_low": .number(68), "target_temp_high": .number(74)])
        let raised = apply(try call("climate", "set_temperature", "climate.t", #"{"target_temp_low": 69, "target_temp_high": 75}"#), thermostat)
        XCTAssertEqual(raised?.attributeDouble("target_temp_low"), 69)
        let heat = apply(try call("climate", "set_hvac_mode", "climate.t", #"{"hvac_mode": "heat"}"#), thermostat)
        XCTAssertEqual(heat?.state, "heat")
        XCTAssertEqual(heat?.attributeDouble("temperature"), 68)
    }

    func testTheAlarmArmsAndDisarms() throws {
        let alarm = entity("alarm_control_panel.home", "disarmed")
        XCTAssertEqual(apply(try call("alarm_control_panel", "alarm_arm_away", "alarm_control_panel.home"), alarm)?.state, "armed_away")
        XCTAssertEqual(apply(try call("alarm_control_panel", "alarm_disarm", "alarm_control_panel.home"), entity("alarm_control_panel.home", "armed_home"))?.state, "disarmed")
    }

    func testMusicPlaysPausesSkipsAndMoves() throws {
        let account = entity("media_player.spotify", "playing", ["media_title": .string("Golden Hour"), "source": .string("Kitchen")])
        XCTAssertEqual(apply(try call("media_player", "media_play_pause", "media_player.spotify"), account)?.state, "paused")
        XCTAssertEqual(apply(try call("media_player", "media_next_track", "media_player.spotify"), account)?.attributeString("media_title"), "Paper Boats")
        XCTAssertEqual(apply(try call("media_player", "select_source", "media_player.spotify", #"{"source": "Patio"}"#), account)?.attributeString("source"), "Patio")
        let played = apply(try call("media_player", "play_media", "media_player.spotify",
                                    #"{"media_content_id": "demo:playlist:1", "media_content_type": "playlist"}"#), entity("media_player.spotify", "idle"))
        XCTAssertEqual(played?.state, "playing")
        XCTAssertEqual(played?.attributeString("media_title"), "Morning Coffee")
        XCTAssertEqual(apply(try call("media_player", "volume_set", "media_player.k", #"{"volume_level": 0.6}"#), entity("media_player.k", "idle"))?.attributeDouble("volume_level"), 0.6)
    }

    func testUnknownCallsChangeNothing() throws {
        XCTAssertNil(apply(try call("remote", "send_command", "remote.tv", #"{"command": "KEY_HOME"}"#), entity("remote.tv", "on")))
        XCTAssertTrue(services.apply(try call("light", "turn_on", "light.missing"), to: []).isEmpty)
    }
}

@MainActor
final class DemoClientTests: XCTestCase {
    func testTheDemoAnswersServiceCallsWithoutASocket() async throws {
        let client = HAWebSocketClient()
        client.showDemo(entities: [HAEntityState(entityId: "light.porch", state: "on", attributes: [:])])
        XCTAssertTrue(client.isDemo)
        XCTAssertEqual(client.connectionState, .connected)

        client.lightTurnOff("light.porch")
        for _ in 0..<40 where client.entity("light.porch")?.state != "off" {
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertEqual(client.entity("light.porch")?.state, "off")

        let result = await client.playMediaChecked("light.porch", contentType: "x", contentId: "y")
        XCTAssertTrue(result.success)

        client.disconnect()
        XCTAssertFalse(client.isDemo)
        XCTAssertTrue(client.entities.isEmpty)
    }
}
