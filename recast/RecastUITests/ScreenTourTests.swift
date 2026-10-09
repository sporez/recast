import XCTest

/// Walks the app's main screens and attaches a screenshot at each step, for checking UI
/// changes by eye. Opt-in: runs only with RECAST_SCREEN_TOUR=1 (see scripts/screen-tour.sh)
/// and needs a real TMDB key already saved in the simulator. Uses live TMDB data, so it
/// takes pictures rather than asserting on content.
final class ScreenTourTests: XCTestCase {
    @MainActor private var app: XCUIApplication!

    override func setUpWithError() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["RECAST_SCREEN_TOUR"] == "1",
                          "Screen tour is opt-in: run scripts/screen-tour.sh")
        continueAfterFailure = true
    }

    /// Settings and Account need no TMDB data, so this runs even without a key in the simulator.
    @MainActor
    func testSettingsTour() throws {
        app = XCUIApplication()
        app.launchArguments += ["-uitest-api-key", "screen-tour-placeholder"]
        app.launch()
        // The placeholder key is rejected, so Account opens once by itself: capture it, then close it
        let done = app.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 8) {
            pause(1)
            snap("s00-account-signed-out")
            done.tap()
            pause(1)
        }
        let gear = app.navigationBars.buttons["Settings"].firstMatch
        guard gear.waitForExistence(timeout: 10) else { return }
        gear.tap()
        pause(2)
        snap("s01-settings")
        let advanced = app.buttons["Advanced"].firstMatch
        if advanced.waitForExistence(timeout: 3) {
            advanced.tap()
            pause(1)
            snap("s02-settings-advanced")
        }
        app.swipeUp()
        app.swipeUp()
        pause(1)
        snap("s03-settings-lists")
        for _ in 0..<4 { app.swipeUp() }
        pause(1)
        snap("s04-settings-about")
    }

    /// The offline banner, forced on with `-uitest-offline`.
    @MainActor
    func testOfflineBannerTour() throws {
        app = XCUIApplication()
        app.launchArguments += ["-uitest-api-key", "screen-tour-placeholder", "-uitest-offline", "1"]
        app.launch()
        let done = app.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 8) {
            done.tap()
            pause(1)
        }
        pause(1)
        snap("s05-offline-discover")
        tab("Lists").tap()
        pause(1)
        snap("s06-offline-lists")
    }

    @MainActor
    func testTour() throws {
        app = XCUIApplication()
        app.launch()
        if app.staticTexts["Setup Required"].waitForExistence(timeout: 3) {
            throw XCTSkip("No TMDB key in this simulator: paste one into Recast → Account first")
        }

        // Discover
        _ = app.navigationBars["Discover"].waitForExistence(timeout: 10)
        pause(3)
        snap("01-discover")

        // Search
        tab("Search").tap()
        pause(3)
        snap("02-search-home")
        search("Dune", shot: "03-search-dune")
        search("Fargo", shot: "04-search-fargo")
        search("Florence Pugh", shot: "05-search-florence-pugh")
        search("Avengers: Secret Wars", shot: "06-search-secret-wars")

        // A movie
        search("Thor: Ragnarok", shot: nil)
        if openFirstResult() {
            pause(4)
            snap("07-thor-top")
            app.swipeUp()
            pause(2)
            snap("08-thor-scrolled")
            app.swipeUp()
            pause(2)
            snap("09-thor-bottom")
            let more = app.buttons["detail.more"].firstMatch
            if more.waitForExistence(timeout: 3) {
                more.tap()
                pause(1)
                snap("10-thor-more-menu")
                dismissMenu()
            }
            goBack()
        }

        // A TV show, a season and a cast member
        search("Friends", shot: nil)
        if openFirstResult() {
            pause(4)
            snap("11-friends-top")
            app.swipeUp()
            pause(2)
            snap("12-friends-scrolled")
            let season = app.buttons.matching(identifier: "season.card").element(boundBy: 1)
            if season.waitForExistence(timeout: 3) {
                season.tap()
                pause(3)
                snap("13-friends-season")
                goBack()
            }
            if let perry = findCastMember(named: "Matthew Perry") {
                perry.tap()
                pause(4)
                snap("14-matthew-perry")
                app.swipeUp()
                pause(2)
                snap("15-matthew-perry-scrolled")
            }
        }

        // Lists
        tab("Lists").tap()
        pause(3)
        snap("16-lists")
    }

}

// MARK: - Helpers

@MainActor
private extension ScreenTourTests {
    /// A tab button: in the bottom tab bar on iPhone, at the top of the screen on iPad.
    func tab(_ name: String) -> XCUIElement {
        let inTabBar = app.tabBars.buttons[name].firstMatch
        return inTabBar.exists ? inTabBar : app.buttons[name].firstMatch
    }

    func snap(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func pause(_ seconds: TimeInterval) {
        _ = app.wait(for: .runningForeground, timeout: 1)
        Thread.sleep(forTimeInterval: seconds)
    }

    func search(_ query: String, shot: String?) {
        let field = app.searchFields.firstMatch
        guard field.waitForExistence(timeout: 5) else { return }
        field.tap()
        if let current = field.value as? String, !current.isEmpty, current != field.placeholderValue {
            field.buttons["Clear text"].firstMatch.tap()
        }
        field.typeText(query)
        pause(3)
        if let shot {
            snap(shot)
        }
    }

    func openFirstResult() -> Bool {
        let result = app.descendants(matching: .any).matching(identifier: "search.result").firstMatch
        guard result.waitForExistence(timeout: 8) else { return false }
        result.tap()
        return true
    }

    func findCastMember(named name: String) -> XCUIElement? {
        let member = app.buttons.matching(NSPredicate(format: "identifier == 'cast.member' AND label BEGINSWITH %@", name)).firstMatch
        let anyMember = app.buttons.matching(identifier: "cast.member").firstMatch
        for _ in 0..<4 where !anyMember.isHittable {
            app.swipeUp()
        }
        for _ in 0..<8 {
            if member.exists && member.isHittable { return member }
            guard anyMember.exists else { return nil }
            anyMember.swipeLeft()
        }
        return member.exists ? member : nil
    }

    func dismissMenu() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)).tap()
        pause(1)
    }

    func goBack() {
        let back = app.navigationBars.buttons.element(boundBy: 0)
        if back.exists {
            back.tap()
            pause(2)
        }
    }
}
