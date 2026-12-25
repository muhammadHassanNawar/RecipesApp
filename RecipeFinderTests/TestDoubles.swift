import Foundation
@testable import RecipeFinder

final class RequestSpy: Cancellable {
    private(set) var isCancelled = false

    func cancel() {
        isCancelled = true
    }
}

/// Records every request, and answers when the test decides.
final class InteractorMock: RecipeSearchInteractorProtocol {
    enum Call: Equatable {
        case search(String, RecipeFilter)
        case page(URL)
    }

    var recentSearches: [String] = []
    private(set) var savedSearches: [String] = []
    private(set) var calls: [Call] = []
    private(set) var requests: [RequestSpy] = []
    private var completions: [Completion] = []

    func saveSearch(_ query: SearchQuery) {
        savedSearches.append(query.text)
    }

    func search(_ query: SearchQuery, filter: RecipeFilter, completion: @escaping Completion) -> Cancellable? {
        record(.search(query.text, filter), completion)
    }

    func loadPage(at url: URL, completion: @escaping Completion) -> Cancellable? {
        record(.page(url), completion)
    }

    func answer(_ index: Int, with result: Result<RecipePage, NetworkError>) {
        completions[index](result)
    }

    private func record(_ call: Call, _ completion: @escaping Completion) -> Cancellable {
        calls.append(call)
        completions.append(completion)
        let request = RequestSpy()
        requests.append(request)
        return request
    }
}

final class SearchViewMock: RecipeSearchViewProtocol {
    private(set) var filterTitles: [String] = []
    private(set) var state: RecipeSearchViewState?
    private(set) var suggestions: [String]?
    private(set) var searchText: String?
    private(set) var endEditingCount = 0
    private(set) var alerts: [String] = []

    var titles: [String] {
        guard case .results(let rows, _) = state else { return [] }
        return rows.map(\.title)
    }

    var footer: PagingFooter? {
        guard case .results(_, let footer) = state else { return nil }
        return footer
    }

    var message: ScreenMessage? {
        guard case .message(let message) = state else { return nil }
        return message
    }

    func showFilters(_ titles: [String], selectedIndex: Int) { filterTitles = titles }
    func render(_ state: RecipeSearchViewState) { self.state = state }
    func showSuggestions(_ suggestions: [String]) { self.suggestions = suggestions }
    func hideSuggestions() { suggestions = nil }
    func setSearchText(_ text: String) { searchText = text }
    func endEditing() { endEditingCount += 1 }
    func showAlert(_ message: String) { alerts.append(message) }
}

final class SearchWireframeMock: RecipeSearchWireframeProtocol {
    private(set) var shownRecipes: [Recipe] = []

    func showDetails(of recipe: Recipe) {
        shownRecipes.append(recipe)
    }
}

final class DetailsViewMock: RecipeDetailsViewProtocol {
    private(set) var recipe: RecipeDetailsViewModel?

    func show(_ recipe: RecipeDetailsViewModel) {
        self.recipe = recipe
    }
}

final class DetailsWireframeMock: RecipeDetailsWireframeProtocol {
    private(set) var openedURLs: [URL] = []
    private(set) var sharedURLs: [URL] = []

    func openWebsite(_ url: URL) { openedURLs.append(url) }
    func share(_ url: URL) { sharedURLs.append(url) }
}

extension Recipe {
    static func stub(_ title: String,
                     source: String = "Kitchen",
                     healthLabels: [String] = [],
                     ingredients: [String] = [],
                     websiteURL: URL? = nil,
                     shareURL: URL? = nil) -> Recipe {
        Recipe(id: title, title: title, source: source, imageURL: nil, healthLabels: healthLabels,
               ingredients: ingredients, websiteURL: websiteURL, shareURL: shareURL)
    }
}
