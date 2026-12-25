import Foundation

protocol RecipeSearchViewProtocol: AnyObject {
    func showFilters(_ titles: [String], selectedIndex: Int)
    func render(_ state: RecipeSearchViewState)
    func showSuggestions(_ suggestions: [String])
    func hideSuggestions()
    func setSearchText(_ text: String)
    func endEditing()
    func showAlert(_ message: String)
}

protocol RecipeSearchPresenterProtocol {
    func viewDidLoad()
    func didEditSearchText(_ text: String)
    func didEndEditing()
    func didTapSearch(_ text: String)
    func didTapCancel()
    func didSelectSuggestion(_ suggestion: String)
    func didSelectFilter(at index: Int)
    func didSelectRecipe(at index: Int)
    func willShowRecipe(at index: Int)
    func didTapRetry()
}

final class RecipeSearchPresenter {
    /// How many rows before the end the next page is requested.
    static let pagingThreshold = 5

    weak var view: RecipeSearchViewProtocol?

    private let interactor: RecipeSearchInteractorProtocol
    private let wireframe: RecipeSearchWireframeProtocol

    private var query: SearchQuery?
    private var filter = RecipeFilter.all
    private var recipes: [Recipe] = []
    private var nextPage: URL?
    private var footer = PagingFooter.none
    private var request: Cancellable?
    /// Changes with every new search, so that late answers to an old one are recognised.
    private var searchNumber = 0

    init(interactor: RecipeSearchInteractorProtocol, wireframe: RecipeSearchWireframeProtocol) {
        self.interactor = interactor
        self.wireframe = wireframe
    }

    deinit {
        request?.cancel()
    }
}

// MARK: - User actions

extension RecipeSearchPresenter: RecipeSearchPresenterProtocol {
    func viewDidLoad() {
        view?.showFilters(RecipeFilter.allCases.map(\.title), selectedIndex: RecipeFilter.allCases.firstIndex(of: filter) ?? 0)
        view?.render(.message(.start))
    }

    func didEditSearchText(_ text: String) {
        let suggestions = interactor.recentSearches
        if text.isEmpty && !suggestions.isEmpty {
            view?.showSuggestions(suggestions)
        } else {
            view?.hideSuggestions()
        }
    }

    func didEndEditing() {
        view?.hideSuggestions()
    }

    func didTapSearch(_ text: String) {
        do {
            let query = try SearchQuery(text)
            view?.setSearchText(query.text)
            view?.endEditing()
            startSearch(query)
        } catch SearchQuery.ValidationError.empty {
            view?.showAlert("Type something to search for, such as an ingredient or a dish.")
        } catch {
            view?.showAlert("Use only English letters and spaces in your search.")
        }
    }

    func didTapCancel() {
        view?.setSearchText(query?.text ?? "")
        view?.endEditing()
    }

    func didSelectSuggestion(_ suggestion: String) {
        didTapSearch(suggestion)
    }

    func didSelectFilter(at index: Int) {
        guard RecipeFilter.allCases.indices.contains(index), RecipeFilter.allCases[index] != filter else { return }
        filter = RecipeFilter.allCases[index]
        if let query = query {
            startSearch(query)
        }
    }

    func didSelectRecipe(at index: Int) {
        guard recipes.indices.contains(index) else { return }
        wireframe.showDetails(of: recipes[index])
    }

    func willShowRecipe(at index: Int) {
        // After a failed page only the retry button asks again, so scrolling can't repeat the error.
        guard index >= recipes.count - Self.pagingThreshold, footer == .none else { return }
        loadNextPage()
    }

    func didTapRetry() {
        if recipes.isEmpty {
            query.map(startSearch)
        } else if footer == .failed {
            loadNextPage()
        }
    }
}

// MARK: - Loading

private extension RecipeSearchPresenter {
    func startSearch(_ query: SearchQuery) {
        self.query = query
        recipes = []
        nextPage = nil
        footer = .none
        view?.render(.loading)
        perform({ interactor.search(query, filter: filter, completion: $0) }, then: { presenter, result in
            presenter.didLoadFirstPage(result, for: query)
        })
    }

    func loadNextPage() {
        guard let url = nextPage else { return }
        footer = .loading
        renderResults()
        perform({ interactor.loadPage(at: url, completion: $0) }, then: { presenter, result in
            presenter.didLoadNextPage(result)
        })
    }

    /// Replaces the current request, and drops its answer if another one has started since.
    func perform(_ send: (@escaping RecipeServiceProtocol.Completion) -> Cancellable?,
                 then handle: @escaping (RecipeSearchPresenter, Result<RecipePage, NetworkError>) -> Void) {
        request?.cancel()
        request = nil
        searchNumber += 1
        let number = searchNumber
        let newRequest = send { [weak self] result in
            guard let self = self, self.searchNumber == number else { return }
            handle(self, result)
        }
        if searchNumber == number {
            request = newRequest
        }
    }

    func didLoadFirstPage(_ result: Result<RecipePage, NetworkError>, for query: SearchQuery) {
        switch result {
        case .success(let page):
            append(page)
            guard !recipes.isEmpty else {
                view?.render(.message(.noResults(for: query.text, filter: filter)))
                return
            }
            interactor.saveSearch(query)
            renderResults()
        case .failure(let error):
            view?.render(.message(.failure(error)))
        }
    }

    func didLoadNextPage(_ result: Result<RecipePage, NetworkError>) {
        switch result {
        case .success(let page):
            footer = .none
            append(page)
        case .failure:
            footer = .failed
        }
        renderResults()
    }

    /// The list can shift between requests, so a recipe may arrive twice. It is shown once.
    func append(_ page: RecipePage) {
        var knownIDs = Set(recipes.map(\.id))
        recipes += page.recipes.filter { knownIDs.insert($0.id).inserted }
        nextPage = page.nextPage
    }

    func renderResults() {
        view?.render(.results(recipes.map(RecipeRow.init), footer: footer))
    }
}

// MARK: - Display text

private extension RecipeRow {
    init(_ recipe: Recipe) {
        self.init(id: recipe.id,
                  title: recipe.title,
                  source: recipe.source,
                  healthLabels: recipe.healthLabels.joined(separator: " · "),
                  imageURL: recipe.imageURL)
    }
}

private extension ScreenMessage {
    static let start = ScreenMessage(symbolName: "fork.knife",
                                     title: "What would you like to cook?",
                                     detail: "Search by ingredient or dish.\nRecipes are provided by Edamam.")

    static func noResults(for text: String, filter: RecipeFilter) -> ScreenMessage {
        let detail = filter == .all
            ? "Check the spelling or try another word."
            : "Try another word, or choose “\(RecipeFilter.all.title)” to search without the \(filter.title) filter."
        return ScreenMessage(symbolName: "magnifyingglass", title: "No recipes for “\(text)”", detail: detail)
    }

    static func failure(_ error: NetworkError) -> ScreenMessage {
        switch error {
        case .offline:
            return ScreenMessage(symbolName: "wifi.slash", title: "You’re offline",
                                 detail: "Check your connection and try again.", canRetry: true)
        case .missingCredentials:
            return ScreenMessage(symbolName: "key", title: "API keys are missing",
                                 detail: "Add your Edamam keys to Config/Secrets.xcconfig and build again.")
        case .unauthorized:
            return ScreenMessage(symbolName: "key", title: "Edamam refused the request",
                                 detail: "Check the API keys, or whether your Edamam plan’s limit is used up.", canRetry: true)
        case .tooManyRequests:
            return ScreenMessage(symbolName: "hourglass", title: "Too many searches",
                                 detail: "Wait a minute and try again.", canRetry: true)
        case .server, .invalidResponse, .failed:
            return ScreenMessage(symbolName: "exclamationmark.triangle", title: "Something went wrong",
                                 detail: "The recipes couldn’t be loaded. Please try again.", canRetry: true)
        }
    }
}
