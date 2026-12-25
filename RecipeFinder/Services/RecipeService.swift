import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

protocol RecipeServiceProtocol {
    typealias Completion = (Result<RecipePage, NetworkError>) -> Void

    /// Fetches the first page of matches. `completion` runs on the main thread, and never after `cancel()`.
    func search(_ query: SearchQuery, filter: RecipeFilter, completion: @escaping Completion) -> Cancellable?

    /// Fetches the page that a previous `RecipePage` pointed to.
    func loadPage(at url: URL, completion: @escaping Completion) -> Cancellable?
}

/// Edamam Recipe Search API, version 2.
final class EdamamRecipeService: RecipeServiceProtocol {
    private static let endpoint = "https://api.edamam.com/api/recipes/v2"
    private static let fields = ["uri", "label", "image", "source", "url", "shareAs", "healthLabels", "ingredientLines"]

    private let client: HTTPClientProtocol
    private let credentials: EdamamCredentials?

    init(client: HTTPClientProtocol, credentials: EdamamCredentials?) {
        self.client = client
        self.credentials = credentials
    }

    func search(_ query: SearchQuery, filter: RecipeFilter, completion: @escaping Completion) -> Cancellable? {
        guard let credentials = credentials else {
            completion(.failure(.missingCredentials))
            return nil
        }
        var items = [
            URLQueryItem(name: "type", value: "public"),
            URLQueryItem(name: "q", value: query.text),
            URLQueryItem(name: "app_id", value: credentials.appID),
            URLQueryItem(name: "app_key", value: credentials.appKey)
        ]
        if let healthLabel = filter.healthLabel {
            items.append(URLQueryItem(name: "health", value: healthLabel))
        }
        items += Self.fields.map { URLQueryItem(name: "field", value: $0) }

        var components = URLComponents(string: Self.endpoint)
        components?.queryItems = items
        guard let url = components?.url else {
            completion(.failure(.failed))
            return nil
        }
        return send(to: url, credentials: credentials, completion: completion)
    }

    func loadPage(at url: URL, completion: @escaping Completion) -> Cancellable? {
        guard let credentials = credentials else {
            completion(.failure(.missingCredentials))
            return nil
        }
        return send(to: url, credentials: credentials, completion: completion)
    }

    private func send(to url: URL, credentials: EdamamCredentials, completion: @escaping Completion) -> Cancellable {
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let userID = credentials.userID {
            request.setValue(userID, forHTTPHeaderField: "Edamam-Account-User")
        }
        return client.send(request) { (result: Result<EdamamSearchResponse, NetworkError>) in
            completion(result.map(\.page))
        }
    }
}
