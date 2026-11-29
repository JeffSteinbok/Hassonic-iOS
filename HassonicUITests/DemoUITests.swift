import XCTest

/// Try the Demo, as App Review would: from the welcome screen, every main tab
/// shows the made-up home, its controls answer, and Exit Demo goes back.
/// Run on a fresh install (or after signing out); screenshots attach to the
/// result bundle. To drive an installed Release build instead of the one the
/// test builds, pass its bundle ID:
/// `TEST_RUNNER_HASSONIC_APP=net.steinbok.Hassonic xcodebuild test …`.
final class DemoUITests: XCTestCase {
    func testTheDemoShowsEveryTabAndExits() throws {
        let app = ProcessInfo.processInfo.environment["HASSONIC_APP"].map(XCUIApplication.init(bundleIdentifier:))
            ?? XCUIApplication()
        app.launch()

        let tryDemo = app.buttons["tryDemo"]
        guard tryDemo.waitForExistence(timeout: 10) else {
            throw XCTSkip("Already signed in; sign out to see the welcome screen.")
        }
        attach(app, "welcome")
        tryDemo.tap()

        XCTAssertTrue(app.otherElements["demoBanner"].waitForExistence(timeout: 10) || app.buttons["exitDemo"].waitForExistence(timeout: 1))
        let tabs = app.tabBars.firstMatch
        XCTAssertTrue(tabs.waitForExistence(timeout: 5))

        // Music: what's playing on the made-up account.
        tabs.buttons["Music"].tap()
        XCTAssertTrue(app.staticTexts["Golden Hour"].waitForExistence(timeout: 5))
        attach(app, "music")

        // Home: a light that turns off when tapped.
        tabs.buttons["Home"].tap()
        let porch = app.switches["Porch Lights"]
        XCTAssertTrue(porch.waitForExistence(timeout: 5))
        attach(app, "home")
        XCTAssertEqual(porch.value as? String, "1")
        porch.switches.firstMatch.tap()
        wait(for: [expectation(for: NSPredicate(format: "value == '0'"), evaluatedWith: porch)], timeout: 5)

        for (tab, name) in [("Remote", "remote"), ("Security", "security"), ("People", "people")] {
            let button = tabs.buttons[tab]
            if !button.exists, tabs.buttons["More"].exists {
                tabs.buttons["More"].tap()
                app.staticTexts[tab].tap()
            } else {
                button.tap()
            }
            sleep(2)
            attach(app, name)
        }

        app.buttons["exitDemo"].tap()
        XCTAssertTrue(app.buttons["tryDemo"].waitForExistence(timeout: 10))
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
