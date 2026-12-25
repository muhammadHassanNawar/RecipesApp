import UIKit
import XCTest
@testable import RecipeFinder

/// Builds the real screens, and checks that nothing keeps them in memory after they close.
@MainActor
final class ModuleTests: XCTestCase {
    func testSearchModuleIsConnectedAndFreed() {
        weak var weakScreen: UIViewController?
        autoreleasepool {
            let dependencies = AppDependencies(
                recipeService: EdamamRecipeService(client: HTTPClient(), credentials: nil),
                searchHistory: SearchHistoryStore(),
                imageLoader: ImageLoader()
            )
            let screen = RecipeSearchModule.build(dependencies: dependencies)
            let search = (screen as? UINavigationController)?.topViewController
            search?.loadViewIfNeeded()
            XCTAssertTrue(search is RecipeSearchViewController)
            weakScreen = search
        }
        XCTAssertNil(weakScreen)
    }

    func testDetailsModuleIsConnectedAndFreed() {
        weak var weakScreen: UIViewController?
        autoreleasepool {
            let recipe = Recipe.stub("Soup", ingredients: ["Salt"], websiteURL: URL(string: "https://example.com"))
            let details = RecipeDetailsModule.build(recipe: recipe, imageLoader: ImageLoader())
            details.loadViewIfNeeded()
            XCTAssertNotNil(details.navigationItem.rightBarButtonItem)
            weakScreen = details
        }
        XCTAssertNil(weakScreen)
    }
}
