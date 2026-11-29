import XCTest
@testable import Hassonic

final class StarterConfigTests: XCTestCase {
    private func entity(_ id: String, _ name: String, state: String = "on", _ attributes: [String: JSONValue] = [:]) -> HAEntityState {
        var attributes = attributes
        attributes["friendly_name"] = .string(name)
        return HAEntityState(entityId: id, state: state, attributes: attributes)
    }

    private var household: [HAEntityState] {
        [
            entity("light.kitchen", "Kitchen"),
            entity("light.porch", "Porch", state: "off"),
            entity("light.old_lamp", "Old Lamp", state: "unavailable"),
            entity("climate.hallway", "Hallway", state: "heat"),
            entity("weather.home", "Home", state: "sunny"),
            entity("cover.garage_door", "Garage: Door", state: "closed"),
            entity("alarm_control_panel.home", "Alarm", state: "disarmed"),
            entity("person.sam", "Sam", state: "home"),
            entity("person.alex", "Alex", state: "not_home"),
            entity("camera.front_door", "Front Door", state: "idle"),
            entity("media_player.spotify_alex", "Spotify Alex", state: "idle",
                   ["source_list": .array([.string("Kitchen Speaker"), .string("Den")])]),
            entity("media_player.kitchen_speaker", "Kitchen Speaker", state: "idle"),
            entity("media_player.den", "Den \"Hi-Fi\"", state: "off"),
            entity("media_player.living_room_tv", "Living Room TV", state: "off", ["device_class": .string("tv")]),
            entity("switch.fan", "Fan"),
        ]
    }

    func testAStarterForAHouseholdLoads() throws {
        let starter = StarterConfig.make(from: household, fileName: "hassonic.yaml")
        let configuration = try AppConfigurationParser.parse(starter.yaml)

        XCTAssertEqual(configuration.dashboard.pages.map(\.id), ["home", "security", "people"])
        let home = configuration.dashboard.pages[0]
        XCTAssertEqual(home.sections.map(\.title), ["Climate", "Lights", "Covers"])
        XCTAssertEqual(home.sections[1].cards.map(\.typeName), ["light", "light"])

        let account = try XCTUnwrap(configuration.media.accounts.first)
        XCTAssertEqual(account.id, "alex")
        XCTAssertEqual(account.displayName, "Alex")
        XCTAssertEqual(account.entityId, "media_player.spotify_alex")
        XCTAssertEqual(account.speakers.map(\.entityId), ["media_player.den", "media_player.kitchen_speaker"])
        XCTAssertEqual(account.speakers.map(\.displayName), ["Den \"Hi-Fi\"", "Kitchen Speaker"])
        XCTAssertEqual(account.speakers.map(\.sourceName), [nil, "Kitchen Speaker"])
    }

    func testItSkipsUnavailableEntitiesAndTVs() {
        let yaml = StarterConfig.make(from: household, fileName: "hassonic.yaml").yaml
        XCTAssertFalse(yaml.contains("light.old_lamp"))
        XCTAssertFalse(yaml.contains("media_player.living_room_tv"))
        XCTAssertTrue(yaml.contains("outside: weather.home"))
    }

    func testCamerasAreNamedInACommentOnly() {
        let yaml = StarterConfig.make(from: household, fileName: "hassonic.yaml").yaml
        let cameraLines = yaml.split(separator: "\n").filter { $0.contains("camera.front_door") }
        XCTAssertEqual(cameraLines.count, 1)
        XCTAssertTrue(cameraLines[0].hasPrefix("#"))
    }

    func testLLMVisionAddsATimeline() throws {
        let entities = household + [entity("calendar.llm_vision_timeline", "LLM Vision Timeline")]
        let configuration = try AppConfigurationParser.parse(StarterConfig.make(from: entities, fileName: "x.yaml").yaml)
        let security = try XCTUnwrap(configuration.dashboard.pages.first { $0.id == "security" })
        XCTAssertEqual(security.sections[0].cards.map(\.typeName), ["alarm", "llm_vision_timeline"])
    }

    func testSpeakersWithoutAnAccountAreLeftCommentedOut() throws {
        let entities = [entity("light.a", "A"), entity("media_player.kitchen", "Kitchen")]
        let starter = StarterConfig.make(from: entities, fileName: "hassonic.yaml")
        let configuration = try AppConfigurationParser.parse(starter.yaml)
        XCTAssertTrue(configuration.media.accounts.isEmpty)
        XCTAssertTrue(starter.yaml.contains("#         - entityId: media_player.kitchen"))
    }

    func testAnEmptyHomeStillGetsAPage() throws {
        let configuration = try AppConfigurationParser.parse(StarterConfig.make(from: [], fileName: "hassonic.yaml").yaml)
        XCTAssertEqual(configuration.dashboard.pages.map(\.id), ["people"])
    }

    func testTheHeaderNamesTheFile() {
        let yaml = StarterConfig.make(from: household, fileName: "myhome.yaml").yaml
        XCTAssertTrue(yaml.contains("Save it as /config/www/myhome.yaml"))
        XCTAssertTrue(yaml.contains("/local/myhome.yaml"))
    }

    func testAFileInAFolderPointsPicturesBesideIt() {
        let yaml = StarterConfig.make(from: [], fileName: "hassonic/dashboard.yaml").yaml
        XCTAssertTrue(yaml.contains("Save it as /config/www/hassonic/dashboard.yaml"))
        XCTAssertTrue(yaml.contains("/local/hassonic/dashboard.yaml"))
        XCTAssertTrue(yaml.contains("/config/www/hassonic/rooms/"))
        XCTAssertTrue(yaml.contains("/local/hassonic/rooms/<file>"))
    }

    func testAPlainFileSaysNothingAboutAFolder() {
        let yaml = StarterConfig.make(from: [], fileName: "myhome.yaml").yaml
        XCTAssertFalse(yaml.contains("/rooms/"))
    }

    func testTheSummaryCountsWhatWentIn() {
        let starter = StarterConfig.make(from: household, fileName: "hassonic.yaml")
        XCTAssertEqual(starter.summary, "2 lights, 1 thermostat, 1 cover, 1 alarm, 2 people, 1 music account, 2 speakers, 1 camera")
        XCTAssertEqual(StarterConfig.make(from: [], fileName: "x.yaml").summary, "Nothing to add yet.")
    }

    func testNamesAreQuotedSafely() {
        XCTAssertEqual(StarterConfig.quoted(#"a "b" \c"#), #""a \"b\" \\c""#)
        XCTAssertEqual(StarterConfig.quoted("yes"), "\"yes\"")
    }
}
