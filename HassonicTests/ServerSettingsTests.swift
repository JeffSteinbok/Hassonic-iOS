import XCTest
@testable import Hassonic

final class ServerSettingsTests: XCTestCase {

    // MARK: Dashboard file

    func testDashboardFileKeepsAPlainName() {
        XCTAssertEqual(ServerSettings.normalizedDashboardFile("steinbokhome.yaml"), "steinbokhome.yaml")
        XCTAssertEqual(ServerSettings.normalizedDashboardFile("home.yml"), "home.yml")
    }

    func testDashboardFileAddsYAMLWhenThereIsNoExtension() {
        XCTAssertEqual(ServerSettings.normalizedDashboardFile("myhome"), "myhome.yaml")
    }

    func testDashboardFileDropsWhatPeopleCopyFromThePath() {
        XCTAssertEqual(ServerSettings.normalizedDashboardFile("  /local/home.yaml \n"), "home.yaml")
        XCTAssertEqual(ServerSettings.normalizedDashboardFile("www/home.yaml"), "home.yaml")
        XCTAssertEqual(ServerSettings.normalizedDashboardFile("/home.yaml"), "home.yaml")
    }

    func testDashboardFileAllowsASubfolder() {
        XCTAssertEqual(ServerSettings.normalizedDashboardFile("dashboards/phone"), "dashboards/phone.yaml")
        XCTAssertEqual(ServerSettings.normalizedDashboardFile("hassonic/dashboard.yaml"), "hassonic/dashboard.yaml")
        XCTAssertEqual(ServerSettings.normalizedDashboardFile("/config/www/hassonic/dashboard.yaml"), "hassonic/dashboard.yaml")
        XCTAssertEqual(ServerSettings.normalizedDashboardFile("/local/hassonic/dashboard"), "hassonic/dashboard.yaml")
    }

    func testDashboardFileRejectsNothingAndPathsOutOfWww() {
        XCTAssertNil(ServerSettings.normalizedDashboardFile(""))
        XCTAssertNil(ServerSettings.normalizedDashboardFile("   "))
        XCTAssertNil(ServerSettings.normalizedDashboardFile("/local/"))
        XCTAssertNil(ServerSettings.normalizedDashboardFile("../secrets.yaml"))
        XCTAssertNil(ServerSettings.normalizedDashboardFile("a/../../b.yaml"))
        XCTAssertNil(ServerSettings.normalizedDashboardFile("home.yaml?x=1"))
    }

    // MARK: Client ID

    func testClientIDKeepsTheAddressExactly() {
        XCTAssertEqual(
            ServerSettings.normalizedClientID("https://jeffsteinbok.github.io/Hassonic-iOS/"),
            "https://jeffsteinbok.github.io/Hassonic-iOS/"
        )
        XCTAssertEqual(
            ServerSettings.normalizedClientID(" http://homeassistant.local:8123/local/hassonic-auth.html "),
            "http://homeassistant.local:8123/local/hassonic-auth.html"
        )
    }

    func testClientIDAssumesHTTPS() {
        XCTAssertEqual(ServerSettings.normalizedClientID("example.github.io/page/"), "https://example.github.io/page/")
    }

    func testClientIDRejectsWhatIndieAuthWont() {
        XCTAssertNil(ServerSettings.normalizedClientID(""))
        XCTAssertNil(ServerSettings.normalizedClientID("hassonic://auth-callback"))
        XCTAssertNil(ServerSettings.normalizedClientID("https://example.com/#frag"))
        XCTAssertNil(ServerSettings.normalizedClientID("https://user@example.com/"))
        XCTAssertNil(ServerSettings.normalizedClientID("https://"))
    }

    // MARK: Saving

    func testTheBuildDefaultIsntSaved() {
        XCTAssertNil(ServerSettings.storedValue("hassonic.yaml", default: "hassonic.yaml"))
        XCTAssertEqual(ServerSettings.storedValue("steinbokhome.yaml", default: "hassonic.yaml"), "steinbokhome.yaml")
    }

    func testTheDefaultsComeFromTheBuild() {
        XCTAssertEqual(ServerSettings.defaultDashboardFile, Bundle.main.object(forInfoDictionaryKey: "ConfigFileName") as? String)
        XCTAssertEqual(ServerSettings.defaultOAuthClientID, Bundle.main.object(forInfoDictionaryKey: "HAOAuthClientID") as? String)
        XCTAssertNotNil(ServerSettings.normalizedClientID(ServerSettings.defaultOAuthClientID))
    }

    // MARK: Push

    func testPushFollowsTheBuildSetting() {
        XCTAssertTrue(PushSupport.isEnabled(infoValue: "YES"))
        XCTAssertFalse(PushSupport.isEnabled(infoValue: "NO"))
        XCTAssertFalse(PushSupport.isEnabled(infoValue: false))
        XCTAssertTrue(PushSupport.isEnabled(infoValue: nil), "a build without the setting keeps push")
    }
}
