import XCTest
@testable import RecipeFinder

final class RecipeDetailsPresenterTests: XCTestCase {
    private let website = URL(string: "https://example.com/recipe")!
    private let sharePage = URL(string: "https://example.com/share")!

    func testShowsTextReadyForDisplay() {
        let view = DetailsViewMock()
        let recipe = Recipe.stub("Soup", healthLabels: ["Vegan", "Keto"], ingredients: ["Salt", "Water"],
                                 websiteURL: website)
        let presenter = RecipeDetailsPresenter(recipe: recipe, wireframe: DetailsWireframeMock())
        presenter.view = view
        presenter.viewDidLoad()

        XCTAssertEqual(view.recipe?.title, "Soup")
        XCTAssertEqual(view.recipe?.source, "From Kitchen")
        XCTAssertEqual(view.recipe?.healthLabels, "Vegan · Keto")
        XCTAssertEqual(view.recipe?.ingredients, "•  Salt\n•  Water")
        XCTAssertEqual(view.recipe?.hasWebsite, true)
        XCTAssertEqual(view.recipe?.canShare, true)
    }

    func testOpensWebsiteAndSharesTheSharePage() {
        let wireframe = DetailsWireframeMock()
        let recipe = Recipe.stub("Soup", websiteURL: website, shareURL: sharePage)
        let presenter = RecipeDetailsPresenter(recipe: recipe, wireframe: wireframe)
        presenter.didTapWebsite()
        presenter.didTapShare()
        XCTAssertEqual(wireframe.openedURLs, [website])
        XCTAssertEqual(wireframe.sharedURLs, [sharePage])
    }

    func testRecipeWithoutLinksHidesBothActions() {
        let view = DetailsViewMock()
        let wireframe = DetailsWireframeMock()
        let presenter = RecipeDetailsPresenter(recipe: .stub("Soup", source: ""), wireframe: wireframe)
        presenter.view = view
        presenter.viewDidLoad()
        presenter.didTapWebsite()
        presenter.didTapShare()

        XCTAssertEqual(view.recipe?.source, "")
        XCTAssertEqual(view.recipe?.hasWebsite, false)
        XCTAssertEqual(view.recipe?.canShare, false)
        XCTAssertEqual(wireframe.openedURLs, [])
        XCTAssertEqual(wireframe.sharedURLs, [])
    }
}
