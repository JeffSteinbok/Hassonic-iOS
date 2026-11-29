import XCTest
@testable import Hassonic

final class ConnectionURLResolverTests: XCTestCase {

    func testUsesInternalURLWhenItAnswers() async {
        let result = await ConnectionURLResolver.resolve(
            externalURLString: "https://external.example.com",
            internalURLString: "http://homeassistant.local:8123",
            probe: { _ in true }
        )
        XCTAssertEqual(result, "http://homeassistant.local:8123")
    }

    func testUsesExternalURLWhenInternalUnreachable() async {
        let result = await ConnectionURLResolver.resolve(
            externalURLString: "https://external.example.com",
            internalURLString: "http://homeassistant.local:8123",
            probe: { _ in false }
        )
        XCTAssertEqual(result, "https://external.example.com")
    }

    func testUsesExternalURLWhenNoInternalURLConfigured() async {
        var probeCalled = false
        let result = await ConnectionURLResolver.resolve(
            externalURLString: "https://external.example.com",
            internalURLString: "",
            probe: { _ in
                probeCalled = true
                return true
            }
        )
        XCTAssertEqual(result, "https://external.example.com")
        XCTAssertFalse(probeCalled, "shouldn't probe at all when no internal URL is configured")
    }

    func testProbesTheInternalURLSpecifically() async {
        var probedURL: URL?
        _ = await ConnectionURLResolver.resolve(
            externalURLString: "https://external.example.com",
            internalURLString: "http://homeassistant.local:8123",
            probe: { url in
                probedURL = url
                return true
            }
        )
        XCTAssertEqual(probedURL, URL(string: "http://homeassistant.local:8123"))
    }
}
