import XCTest

/// Runs the main journey with built-in sample recipes, so it needs neither a connection nor API keys.
final class RecipeFinderUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-useSampleData"]
        app.launch()
    }

    private func search(for text: String) {
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(text + "\n")
    }

    func testSearchFilterAndOpenARecipe() {
        search(for: "tomato")
        let recipes = app.tables["recipes"]
        XCTAssertTrue(recipes.cells.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(recipes.cells.count, 4)

        app.segmentedControls["filters"].buttons["Vegan"].tap()
        XCTAssertTrue(recipes.staticTexts["Tomato Basil Soup"].waitForExistence(timeout: 5))
        XCTAssertEqual(recipes.cells.count, 2)

        recipes.staticTexts["Tomato Basil Soup"].tap()
        XCTAssertTrue(app.staticTexts["recipeTitle"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["View Full Recipe"].exists)
    }

    func testRecentSearchIsSuggested() {
        search(for: "chicken")
        XCTAssertTrue(app.staticTexts["Lemon Herb Chicken"].waitForExistence(timeout: 5))

        let field = app.searchFields.firstMatch
        field.tap()
        field.buttons.firstMatch.tap()
        XCTAssertTrue(app.tables["suggestions"].staticTexts["chicken"].waitForExistence(timeout: 5))
    }

    func testInvalidSearchIsExplained() {
        search(for: "7up")
        XCTAssertTrue(app.alerts.buttons["OK"].waitForExistence(timeout: 5))
    }
}
