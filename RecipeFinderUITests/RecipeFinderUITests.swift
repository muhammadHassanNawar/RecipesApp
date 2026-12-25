import XCTest

/// Runs the main journeys with built-in sample recipes, so it needs neither a connection nor API keys.
final class RecipeFinderUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-useSampleData"]
        app.launch()
    }

    func testSearchFilterAndOpenARecipe() {
        app.search(for: "tomato")
        let recipes = app.tables["recipes"]
        XCTAssertTrue(recipes.cells.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(recipes.cells.count, 4)
        XCTAssertTrue(app.edamamBadge.isHittable)

        app.segmentedControls["filters"].buttons["Vegan"].tap()
        XCTAssertTrue(recipes.staticTexts["Tomato Basil Soup"].waitForExistence(timeout: 5))
        XCTAssertEqual(recipes.cells.count, 2)

        recipes.staticTexts["Tomato Basil Soup"].tap()
        XCTAssertTrue(app.staticTexts["recipeTitle"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Ingredients"].exists)
        app.swipeUp()
        XCTAssertTrue(app.edamamBadge.isHittable)

        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(recipes.cells.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(recipes.cells.count, 2)
    }

    func testShareAndWebsiteOpen() {
        app.search(for: "chicken")
        app.tables["recipes"].staticTexts["Lemon Herb Chicken"].tap()

        let share = app.navigationBars.buttons["Share"]
        XCTAssertTrue(share.waitForExistence(timeout: 5))
        share.tap()
        XCTAssertTrue(app.otherElements["ActivityListView"].waitForExistence(timeout: 10))
        app.terminate()

        app.launch()
        app.search(for: "chicken")
        app.tables["recipes"].staticTexts["Lemon Herb Chicken"].tap()
        let website = app.buttons["View Full Recipe"]
        XCTAssertTrue(website.waitForExistence(timeout: 5))
        website.tap()
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 15))
    }

    func testRecentSearchIsSuggestedAndRepeated() {
        app.search(for: "chicken")
        XCTAssertTrue(app.staticTexts["Lemon Herb Chicken"].waitForExistence(timeout: 5))

        let field = app.searchFields.firstMatch
        field.tap()
        field.buttons.firstMatch.tap()
        let suggestion = app.tables["suggestions"].staticTexts["chicken"]
        XCTAssertTrue(suggestion.waitForExistence(timeout: 5))
        suggestion.tap()
        XCTAssertTrue(app.staticTexts["Lemon Herb Chicken"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.tables["suggestions"].exists)
    }

    func testInvalidSearchIsExplained() {
        app.search(for: "7up")
        XCTAssertTrue(app.alerts.buttons["OK"].waitForExistence(timeout: 5))
    }

    func testNoResultsAndConnectionErrorsAreExplained() {
        app.search(for: "zebra")
        XCTAssertTrue(app.staticTexts["No recipes for “zebra”"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Try Again"].exists)

        app.terminate()
        app.launch()
        app.search(for: "offline")
        XCTAssertTrue(app.staticTexts["You’re offline"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Try Again"].exists)
    }
}

extension XCUIApplication {
    var edamamBadge: XCUIElement {
        images["Powered by Edamam"]
    }

    func search(for text: String) {
        let field = searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(text + "\n")
    }
}
