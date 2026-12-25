import XCTest
@testable import RecipeFinder

final class RecipeSearchPresenterTests: XCTestCase {
    private var interactor: InteractorMock!
    private var view: SearchViewMock!
    private var wireframe: SearchWireframeMock!
    private var presenter: RecipeSearchPresenter!

    private let page2 = URL(string: "https://api.edamam.com/page-2")!
    private let page3 = URL(string: "https://api.edamam.com/page-3")!

    override func setUp() {
        super.setUp()
        interactor = InteractorMock()
        view = SearchViewMock()
        wireframe = SearchWireframeMock()
        presenter = RecipeSearchPresenter(interactor: interactor, wireframe: wireframe)
        presenter.view = view
        presenter.viewDidLoad()
    }

    override func tearDown() {
        presenter = nil
        wireframe = nil
        view = nil
        interactor = nil
        super.tearDown()
    }

    private func page(_ titles: String..., next: URL? = nil) -> Result<RecipePage, NetworkError> {
        .success(RecipePage(recipes: titles.map { Recipe.stub($0) }, nextPage: next))
    }

    // MARK: Start

    func testStartShowsFiltersAndMessageWithoutSearching() {
        XCTAssertEqual(view.filterTitles, ["All", "Low Sugar", "Keto", "Vegan"])
        XCTAssertNotNil(view.message)
        XCTAssertEqual(interactor.calls, [])
    }

    // MARK: Searching

    func testSearchShowsLoadingThenResultsAndSavesTheSearch() {
        presenter.didTapSearch("  chicken   soup ")
        XCTAssertEqual(view.state, .loading)
        XCTAssertEqual(view.searchText, "chicken soup")
        XCTAssertEqual(interactor.calls, [.search("chicken soup", .all)])

        interactor.answer(0, with: page("Soup"))
        XCTAssertEqual(view.titles, ["Soup"])
        XCTAssertEqual(interactor.savedSearches, ["chicken soup"])
    }

    func testInvalidTextIsExplainedAndNotSent() {
        presenter.didTapSearch("   ")
        presenter.didTapSearch("7up")
        XCTAssertEqual(view.alerts.count, 2)
        XCTAssertEqual(interactor.calls, [])
    }

    func testNoResultsShowsMessageAndIsNotSaved() {
        presenter.didTapSearch("qwerty")
        interactor.answer(0, with: page())
        XCTAssertEqual(view.message?.title, "No recipes for “qwerty”")
        XCTAssertEqual(interactor.savedSearches, [])
    }

    func testNewSearchCancelsTheOldOneAndIgnoresItsLateAnswer() {
        presenter.didTapSearch("fish")
        presenter.didTapSearch("rice")
        XCTAssertTrue(interactor.requests[0].isCancelled)

        interactor.answer(1, with: page("Rice"))
        interactor.answer(0, with: page("Fish"))
        XCTAssertEqual(view.titles, ["Rice"])
        XCTAssertEqual(interactor.savedSearches, ["rice"])
    }

    func testFailedSearchCanBeRetried() {
        presenter.didTapSearch("fish")
        interactor.answer(0, with: .failure(.offline))
        XCTAssertEqual(view.message?.canRetry, true)

        presenter.didTapRetry()
        interactor.answer(1, with: page("Fish"))
        XCTAssertEqual(view.titles, ["Fish"])
    }

    func testMissingKeysAreExplainedWithoutRetry() {
        presenter.didTapSearch("fish")
        interactor.answer(0, with: .failure(.missingCredentials))
        XCTAssertEqual(view.message?.title, "API keys are missing")
        XCTAssertEqual(view.message?.canRetry, false)
    }

    // MARK: Filters

    func testFilterRepeatsTheShownSearchEvenWhileLoading() {
        presenter.didTapSearch("fish")
        presenter.didEditSearchText("something else")
        presenter.didSelectFilter(at: 3)
        XCTAssertEqual(interactor.calls, [.search("fish", .all), .search("fish", .vegan)])
        XCTAssertTrue(interactor.requests[0].isCancelled)
    }

    func testFilterBeforeAnySearchIsRememberedAndSendsNothing() {
        presenter.didSelectFilter(at: 2)
        XCTAssertEqual(interactor.calls, [])
        presenter.didTapSearch("fish")
        XCTAssertEqual(interactor.calls, [.search("fish", .keto)])
    }

    func testSameOrUnknownFilterDoesNothing() {
        presenter.didTapSearch("fish")
        presenter.didSelectFilter(at: 0)
        presenter.didSelectFilter(at: -1)
        presenter.didSelectFilter(at: 9)
        XCTAssertEqual(interactor.calls.count, 1)
    }

    // MARK: Paging

    func testNextPageIsAppendedWithoutDuplicates() {
        presenter.didTapSearch("fish")
        interactor.answer(0, with: page("A", "B", next: page2))
        presenter.willShowRecipe(at: 1)
        XCTAssertEqual(view.footer, .loading)
        XCTAssertEqual(interactor.calls.last, .page(page2))

        interactor.answer(1, with: page("B", "C", next: page3))
        XCTAssertEqual(view.titles, ["A", "B", "C"])
        XCTAssertEqual(view.footer, PagingFooter.none)
    }

    func testNextPageIsRequestedOnceAndOnlyNearTheEnd() {
        presenter.didTapSearch("fish")
        let recipes = (0..<20).map { Recipe.stub("\($0)") }
        interactor.answer(0, with: .success(RecipePage(recipes: recipes, nextPage: page2)))

        presenter.willShowRecipe(at: 14)
        XCTAssertEqual(interactor.calls.count, 1)
        presenter.willShowRecipe(at: 15)
        presenter.willShowRecipe(at: 16)
        XCTAssertEqual(interactor.calls.count, 2)
    }

    func testLastPageStopsPaging() {
        presenter.didTapSearch("fish")
        interactor.answer(0, with: page("A"))
        presenter.willShowRecipe(at: 0)
        XCTAssertEqual(interactor.calls.count, 1)
    }

    func testFailedPageKeepsResultsAndIsRepeatedOnlyByRetry() {
        presenter.didTapSearch("fish")
        interactor.answer(0, with: page("A", next: page2))
        presenter.willShowRecipe(at: 0)
        interactor.answer(1, with: .failure(.offline))
        XCTAssertEqual(view.titles, ["A"])
        XCTAssertEqual(view.footer, .failed)

        presenter.willShowRecipe(at: 0)
        XCTAssertEqual(interactor.calls.count, 2)

        presenter.didTapRetry()
        XCTAssertEqual(interactor.calls.last, .page(page2))
        interactor.answer(2, with: page("B"))
        XCTAssertEqual(view.titles, ["A", "B"])
    }

    func testNewSearchDropsThePageThatWasLoading() {
        presenter.didTapSearch("fish")
        interactor.answer(0, with: page("Fish", next: page2))
        presenter.willShowRecipe(at: 0)
        presenter.didTapSearch("rice")
        interactor.answer(1, with: page("More fish"))
        interactor.answer(2, with: page("Rice"))
        XCTAssertEqual(view.titles, ["Rice"])
    }

    // MARK: Suggestions

    func testSuggestionsShowOnlyWhileTheFieldIsEmpty() {
        interactor.recentSearches = ["fish", "rice"]
        presenter.didEditSearchText("")
        XCTAssertEqual(view.suggestions, ["fish", "rice"])
        presenter.didEditSearchText("f")
        XCTAssertNil(view.suggestions)
        presenter.didEditSearchText("")
        presenter.didEndEditing()
        XCTAssertNil(view.suggestions)
    }

    func testSuggestionsStayHiddenWithoutHistory() {
        presenter.didEditSearchText("")
        XCTAssertNil(view.suggestions)
    }

    func testSelectingASuggestionSearchesForIt() {
        presenter.didSelectSuggestion("rice")
        XCTAssertEqual(view.searchText, "rice")
        XCTAssertEqual(view.endEditingCount, 1)
        XCTAssertEqual(interactor.calls, [.search("rice", .all)])
    }

    func testCancelRestoresTheShownSearch() {
        presenter.didTapSearch("fish")
        presenter.didTapCancel()
        XCTAssertEqual(view.searchText, "fish")
        XCTAssertEqual(view.endEditingCount, 2)
    }

    // MARK: Navigation and memory

    func testSelectingARecipeOpensItAndIgnoresUnknownRows() {
        presenter.didTapSearch("fish")
        interactor.answer(0, with: page("A", "B"))
        presenter.didSelectRecipe(at: 1)
        presenter.didSelectRecipe(at: 7)
        XCTAssertEqual(wireframe.shownRecipes.map(\.title), ["B"])
    }

    func testPresenterIsFreedAndCancelsItsRequest() {
        presenter.didTapSearch("fish")
        let isFreed = { [weak presenter = self.presenter] in presenter == nil }
        presenter = nil
        XCTAssertTrue(isFreed())
        XCTAssertTrue(interactor.requests[0].isCancelled)
    }
}
