import XCTest

/// The connect screen a new install sees: the dashboard file and, under
/// Advanced, the sign-in client ID, both filled in with the build's defaults.
/// Run on a fresh install (or after signing out); the screenshots attach to
/// the result bundle.
final class ConnectScreenUITests: XCTestCase {
    func testConnectScreenOffersDashboardFileAndClientID() throws {
        let app = XCUIApplication()
        app.launch()

        let getStarted = app.buttons["Get Started"]
        guard getStarted.waitForExistence(timeout: 10) else {
            throw XCTSkip("Already signed in; sign out to see the connect screen.")
        }
        attach(app, "welcome")
        getStarted.tap()

        let dashboardFile = app.textFields["dashboardFileField"]
        XCTAssertTrue(dashboardFile.waitForExistence(timeout: 5))
        let file = dashboardFile.value as? String ?? ""
        XCTAssertTrue(file.hasSuffix(".yaml"), "dashboard file defaults to the build's, got \(file)")
        XCTAssertTrue(app.staticTexts["Dashboard file"].exists)
        attach(app, "connect")

        app.buttons["Advanced Connection Settings"].tap()
        let clientID = app.textFields["clientIDField"]
        XCTAssertTrue(clientID.waitForExistence(timeout: 5))
        XCTAssertTrue((clientID.value as? String ?? "").hasPrefix("https://"))
        attach(app, "connect-advanced")

        // A path out of the www folder can't be saved.
        // Tapped at its right edge, the cursor lands after the text.
        dashboardFile.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5)).tap()
        dashboardFile.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: file.count + 2))
        dashboardFile.typeText("../secrets\n")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Enter a file name'")).firstMatch
            .waitForExistence(timeout: 3))
        attach(app, "connect-invalid-file")
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
