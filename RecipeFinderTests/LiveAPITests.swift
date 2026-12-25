import XCTest
@testable import RecipeFinder

/// Talks to the real Edamam API with the keys from `Config/Secrets.xcconfig`.
/// Skipped unless `RUN_LIVE_API_TESTS` is ticked in the scheme's test arguments, because it uses up the plan's limit.
final class LiveAPITests: XCTestCase {
    private var service: EdamamRecipeService!

    override func setUpWithError() throws {
        try super.setUpWithError()
        try XCTSkipUnless(ProcessInfo.processInfo.environment["RUN_LIVE_API_TESTS"] == "1", "Live API tests are off")
        let credentials = try XCTUnwrap(EdamamCredentials(bundle: .main), "Config/Secrets.xcconfig has no keys")
        service = EdamamRecipeService(client: HTTPClient(), credentials: credentials)
    }

    private func answer(_ send: (@escaping RecipeServiceProtocol.Completion) -> Cancellable?) throws -> RecipePage {
        let answered = expectation(description: "answered")
        var received: Result<RecipePage, NetworkError>?
        let request = send {
            received = $0
            answered.fulfill()
        }
        wait(for: [answered], timeout: 30)
        withExtendedLifetime(request) {}
        return try XCTUnwrap(received).get()
    }

    func testSearchReturnsCompleteRecipesAndASecondPage() throws {
        let query = try SearchQuery("chicken")
        let first = try answer { service.search(query, filter: .all, completion: $0) }
        XCTAssertEqual(first.recipes.count, 20)
        for recipe in first.recipes {
            XCTAssertFalse(recipe.title.isEmpty)
            XCTAssertFalse(recipe.source.isEmpty, recipe.title)
            XCTAssertFalse(recipe.ingredients.isEmpty, recipe.title)
            XCTAssertNotNil(recipe.imageURL, recipe.title)
            XCTAssertNotNil(recipe.websiteURL, recipe.title)
        }

        let nextPage = try XCTUnwrap(first.nextPage)
        XCTAssertEqual(nextPage.query?.contains("app_key"), false)
        let second = try answer { service.loadPage(at: nextPage, completion: $0) }
        XCTAssertFalse(second.recipes.isEmpty)
        XCTAssertNotEqual(first.recipes.map(\.id), second.recipes.map(\.id))
    }

    func testFiltersReturnOnlyMatchingRecipes() throws {
        let expectedLabels: [(RecipeFilter, String)] = [(.lowSugar, "Low Sugar"), (.keto, "Keto-Friendly"), (.vegan, "Vegan")]
        for (filter, label) in expectedLabels {
            let query = try SearchQuery("salad")
            let page = try answer { service.search(query, filter: filter, completion: $0) }
            XCTAssertFalse(page.recipes.isEmpty, label)
            for recipe in page.recipes {
                XCTAssertTrue(recipe.healthLabels.contains(label), "\(recipe.title) is not \(label)")
            }
        }
    }

    func testUnknownWordReturnsNoRecipes() throws {
        let query = try SearchQuery("qzxqzxqzx")
        let page = try answer { service.search(query, filter: .all, completion: $0) }
        XCTAssertTrue(page.recipes.isEmpty)
        XCTAssertNil(page.nextPage)
    }

    func testWrongKeysAreReportedAsUnauthorized() throws {
        let wrong = EdamamCredentials(appID: "wrong", appKey: "wrong", userID: "test")
        let service = EdamamRecipeService(client: HTTPClient(), credentials: wrong)
        let query = try SearchQuery("soup")
        XCTAssertThrowsError(try answer { service.search(query, filter: .all, completion: $0) }) {
            XCTAssertEqual($0 as? NetworkError, .unauthorized)
        }
    }
}
