import XCTest

/// Uses the app with real recipes from Edamam, in light and dark mode.
/// Skipped unless `RUN_LIVE_API_TESTS` is ticked in the scheme's test arguments.
/// With `SCREENSHOT_DIR` ticked too, it also renews the README's screenshots.
final class LiveJourneyUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        try super.setUpWithError()
        try XCTSkipUnless(ProcessInfo.processInfo.environment["RUN_LIVE_API_TESTS"] == "1", "Live API tests are off")
        continueAfterFailure = false
        XCUIDevice.shared.appearance = .light
        app = XCUIApplication()
        app.launch()
    }

    override func tearDown() {
        XCUIDevice.shared.appearance = .light
        super.tearDown()
    }

    func testRealSearchScrollFilterAndDetails() throws {
        XCTAssertTrue(app.staticTexts["What would you like to cook?"].waitForExistence(timeout: 10))
        try saveScreenshot("start")

        app.search(for: "pasta")
        let recipes = app.tables["recipes"]
        XCTAssertTrue(recipes.cells["recipe-0"].waitForExistence(timeout: 30))
        waitForImages()
        try saveScreenshot("results")

        // The first page has 20 recipes, numbered from 0, so higher numbers can only come from the second.
        let isOnSecondPage = NSPredicate(format: "identifier MATCHES %@", "recipe-[2-9][0-9]")
        let secondPage = recipes.cells.matching(isOnSecondPage).firstMatch
        for _ in 0..<15 where !secondPage.exists {
            recipes.swipeUp()
        }
        XCTAssertTrue(secondPage.waitForExistence(timeout: 30))
        XCTAssertTrue(app.edamamBadge.isHittable, "The badge must stay visible while the results scroll")

        app.segmentedControls["filters"].buttons["Vegan"].tap()
        XCTAssertTrue(recipes.cells["recipe-0"].waitForExistence(timeout: 30))
        waitForImages()
        XCUIDevice.shared.appearance = .dark
        waitForImages()
        XCTAssertTrue(app.edamamBadge.isHittable)
        try saveScreenshot("results-dark")
        XCUIDevice.shared.appearance = .light

        recipes.cells["recipe-0"].tap()
        XCTAssertTrue(app.staticTexts["recipeTitle"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Ingredients"].exists)
        waitForImages()
        try saveScreenshot("details")
    }

    /// Pictures have no text to wait for, so the test gives them a moment.
    private func waitForImages() {
        Thread.sleep(forTimeInterval: 4)
    }

    private func saveScreenshot(_ name: String) throws {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let directory = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] {
            try screenshot.pngRepresentation.write(to: URL(fileURLWithPath: directory).appendingPathComponent("\(name).png"))
        }
    }
}
