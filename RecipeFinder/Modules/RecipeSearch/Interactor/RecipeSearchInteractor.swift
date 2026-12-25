import Foundation

protocol RecipeSearchInteractorProtocol {
    typealias Completion = RecipeServiceProtocol.Completion

    var recentSearches: [String] { get }
    func saveSearch(_ query: SearchQuery)
    func search(_ query: SearchQuery, filter: RecipeFilter, completion: @escaping Completion) -> Cancellable?
    func loadPage(at url: URL, completion: @escaping Completion) -> Cancellable?
}

final class RecipeSearchInteractor: RecipeSearchInteractorProtocol {
    private let service: RecipeServiceProtocol
    private let history: SearchHistoryStoreProtocol

    init(service: RecipeServiceProtocol, history: SearchHistoryStoreProtocol) {
        self.service = service
        self.history = history
    }

    var recentSearches: [String] {
        history.searches
    }

    func saveSearch(_ query: SearchQuery) {
        history.add(query.text)
    }

    func search(_ query: SearchQuery, filter: RecipeFilter, completion: @escaping Completion) -> Cancellable? {
        service.search(query, filter: filter, completion: completion)
    }

    func loadPage(at url: URL, completion: @escaping Completion) -> Cancellable? {
        service.loadPage(at: url, completion: completion)
    }
}
