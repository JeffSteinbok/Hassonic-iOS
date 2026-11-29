import XCTest
@testable import Hassonic

final class AppURLSchemeTests: XCTestCase {
    func testTheBuildsSchemeIsUsed() {
        XCTAssertEqual(AppURLScheme.resolve(infoValue: "steinbokhome"), "steinbokhome")
        XCTAssertEqual(AppURLScheme.resolve(infoValue: " MyHome "), "myhome")
    }

    func testAnUnusableSchemeFallsBackToHassonic() {
        XCTAssertEqual(AppURLScheme.resolve(infoValue: nil), "hassonic")
        XCTAssertEqual(AppURLScheme.resolve(infoValue: ""), "hassonic")
        XCTAssertEqual(AppURLScheme.resolve(infoValue: "$(APP_URL_SCHEME)"), "hassonic")
        XCTAssertEqual(AppURLScheme.resolve(infoValue: "1home"), "hassonic")
        XCTAssertEqual(AppURLScheme.resolve(infoValue: "my home"), "hassonic")
    }

    func testTheBuildsSchemeMatchesWhatItRegisters() throws {
        let types = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]])
        let registered = types.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
        XCTAssertTrue(registered.contains(AppURLScheme.current), "\(registered) should list \(AppURLScheme.current)")
    }

    func testLinksAndSignInUseTheBuildsScheme() {
        XCTAssertEqual(AppURLScheme.url("music")?.scheme, AppURLScheme.current)
        XCTAssertEqual(HAOAuthClient.redirectURIString, "\(AppURLScheme.current)://auth-callback")
    }

    @MainActor
    func testTheRouterFollowsBothTheBuildsSchemeAndHassonic() throws {
        XCTAssertTrue(AppRouter.schemes.contains(AppURLScheme.current))
        XCTAssertTrue(AppRouter.schemes.contains("hassonic"))
        XCTAssertNotNil(NotificationLink.url(from: ["url": "hassonic://assistant"]))
        XCTAssertNotNil(NotificationLink.url(from: ["url": "\(AppURLScheme.current)://assistant"]))
        XCTAssertNil(NotificationLink.url(from: ["url": "otherapp://assistant"]))
    }
}
