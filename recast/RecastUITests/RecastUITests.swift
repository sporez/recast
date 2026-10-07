import XCTest

final class RecastUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Smoke test: the app launches to its three tabs (behind the setup sheet when no API key is set).
    @MainActor
    func testLaunchShowsTabs() throws {
        let app = XCUIApplication()
        app.launch()

        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 10))
        for tab in ["Discover", "Search", "Lists"] {
            XCTAssertTrue(tabBar.buttons[tab].exists, "Missing \(tab) tab")
        }
    }

    /// Re-tapping the selected Search tab should focus the search field and show the keyboard.
    @MainActor
    func testRetappingSearchTabFocusesSearchField() throws {
        let app = XCUIApplication()
        // A placeholder key skips the first-run setup sheet for this launch only (never saved); network calls just fail
        app.launchArguments += ["-uitest-api-key", "ui-test-placeholder"]
        app.launch()

        // The placeholder key is rejected, so Account opens once by itself: close it first
        let done = app.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 8) {
            done.tap()
        }

        let searchTab = app.tabBars.buttons["Search"]
        XCTAssertTrue(searchTab.waitForExistence(timeout: 10))
        searchTab.tap()
        XCTAssertFalse(app.keyboards.firstMatch.waitForExistence(timeout: 1), "Keyboard shouldn't appear on first tap")

        searchTab.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3), "Second tap should focus search")

        // Dismiss, then re-tap again
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3))
        searchTab.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3), "Re-tap after cancel should focus search")

        // Leave and come back: first tap just switches tabs, second focuses
        app.tabBars.buttons["Discover"].tap()
        searchTab.tap()
        searchTab.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3), "Re-tap after switching tabs should focus search")
    }
}
