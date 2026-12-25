import XCTest
@testable import RecipeFinder

final class ServicesTests: XCTestCase {
    // MARK: Search text

    func testSearchQueryTidiesSpaces() throws {
        XCTAssertEqual(try SearchQuery(" red\n lentil  soup ").text, "red lentil soup")
    }

    func testSearchQueryRejectsEmptyAndNonEnglishText() {
        for input in ["", "   ", "\n"] {
            XCTAssertThrowsError(try SearchQuery(input)) { XCTAssertEqual($0 as? SearchQuery.ValidationError, .empty) }
        }
        for input in ["7up", "crème", "دجاج", "a&b=c", "🍕"] {
            XCTAssertThrowsError(try SearchQuery(input)) {
                XCTAssertEqual($0 as? SearchQuery.ValidationError, .unsupportedCharacters)
            }
        }
    }

    // MARK: Web addresses

    func testOnlyCompleteWebAddressesAreAccepted() {
        XCTAssertNotNil(URL(webAddress: "http://example.com/a"))
        XCTAssertNotNil(URL(webAddress: "HTTPS://example.com"))
        for address in [nil, "", "www.example.com", "ftp://example.com", "javascript:alert(1)", "https://"] {
            XCTAssertNil(URL(webAddress: address), address ?? "nil")
        }
    }

    // MARK: Request

    func testSearchRequestContainsEverythingEdamamNeeds() throws {
        let client = HTTPClientMock()
        let service = EdamamRecipeService(client: client,
                                          credentials: EdamamCredentials(appID: "id", appKey: "key", userID: "me"))
        _ = service.search(try SearchQuery("red soup"), filter: .keto) { _ in }

        let request = try XCTUnwrap(client.requests.first)
        let components = try XCTUnwrap(URLComponents(url: XCTUnwrap(request.url), resolvingAgainstBaseURL: false))
        let items = components.queryItems ?? []
        func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
        XCTAssertEqual(components.host, "api.edamam.com")
        XCTAssertEqual(components.path, "/api/recipes/v2")
        XCTAssertEqual(value("type"), "public")
        XCTAssertEqual(value("q"), "red soup")
        XCTAssertEqual(value("health"), "keto-friendly")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Basic aWQ6a2V5")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Edamam-Account-User"), "me")
    }

    func testKeysNeverAppearInAnAddress() throws {
        let client = HTTPClientMock()
        let service = EdamamRecipeService(client: client,
                                          credentials: EdamamCredentials(appID: "secretID", appKey: "secretKey"))
        _ = service.search(try SearchQuery("soup"), filter: .all) { _ in }

        let json = #"""
        {"_links": {"next": {"href": "https://api.edamam.com/api/recipes/v2?q=a%20b&app_id=secretID&_cont=x%3D%2By&app_key=secretKey"}}, "hits": []}
        """#
        let nextPage = try JSONDecoder().decode(EdamamSearchResponse.self, from: Data(json.utf8)).page.nextPage
        _ = service.loadPage(at: try XCTUnwrap(nextPage)) { _ in }

        XCTAssertEqual(client.requests.count, 2)
        for request in client.requests {
            XCTAssertEqual(request.url?.absoluteString.contains("secret"), false)
            XCTAssertNotNil(request.value(forHTTPHeaderField: "Authorization"))
        }
        XCTAssertEqual(nextPage?.query, "q=a%20b&_cont=x%3D%2By")
    }

    func testAllFilterSendsNoHealthLabel() throws {
        let client = HTTPClientMock()
        let service = EdamamRecipeService(client: client, credentials: EdamamCredentials(appID: "id", appKey: "key"))
        _ = service.search(try SearchQuery("soup"), filter: .all) { _ in }
        XCTAssertEqual(client.requests.first?.url?.query?.contains("health="), false)
        XCTAssertNil(client.requests.first?.value(forHTTPHeaderField: "Edamam-Account-User"))
    }

    func testMissingKeysFailWithoutARequest() throws {
        XCTAssertNil(EdamamCredentials(appID: "", appKey: "key"))
        XCTAssertNil(EdamamCredentials(appID: "id", appKey: nil))

        let client = HTTPClientMock()
        var result: Result<RecipePage, NetworkError>?
        _ = EdamamRecipeService(client: client, credentials: nil).search(try SearchQuery("soup"), filter: .all) { result = $0 }
        XCTAssertEqual(result, .failure(.missingCredentials))
        XCTAssertTrue(client.requests.isEmpty)
    }

    // MARK: Response

    func testResponseIsDecodedAndMalformedRecipesAreSkipped() throws {
        let json = """
        {"_links": {"next": {"href": "https://api.edamam.com/api/recipes/v2?_cont=abc", "title": "Next page"}},
         "hits": [
          {"recipe": {"uri": "r1", "label": "Soup", "image": "https://example.com/a.jpg", "source": "Kitchen",
                      "url": "http://example.com", "shareAs": "not a link", "healthLabels": ["Vegan"],
                      "ingredientLines": ["Salt"]}},
          {"recipe": {"uri": "r2"}},
          {"other": 1},
          {"recipe": {"label": "Only a title"}}
        ]}
        """
        let page = try JSONDecoder().decode(EdamamSearchResponse.self, from: Data(json.utf8)).page
        XCTAssertEqual(page.recipes.map(\.title), ["Soup", "Only a title"])
        XCTAssertEqual(page.recipes[0].ingredients, ["Salt"])
        XCTAssertEqual(page.recipes[0].websiteURL?.absoluteString, "http://example.com")
        XCTAssertNil(page.recipes[0].shareURL)
        XCTAssertEqual(page.nextPage?.query, "_cont=abc")
    }

    func testNextPageIsFollowedOnlyToEdamam() throws {
        for address in ["https://evil.example/api", "http://api.edamam.com/api"] {
            let json = #"{"_links": {"next": {"href": "\#(address)"}}, "hits": []}"#
            XCTAssertNil(try JSONDecoder().decode(EdamamSearchResponse.self, from: Data(json.utf8)).page.nextPage)
        }
        let lastPage = #"{"_links": {}, "hits": []}"#
        XCTAssertNil(try JSONDecoder().decode(EdamamSearchResponse.self, from: Data(lastPage.utf8)).page.nextPage)
    }

    func testStatusCodesAndFailuresBecomeClearErrors() {
        XCTAssertEqual(decode(status: 200, body: "[1]"), .success([1]))
        XCTAssertEqual(decode(status: 200, body: "<html>"), .failure(.invalidResponse))
        XCTAssertEqual(decode(status: 401), .failure(.unauthorized))
        XCTAssertEqual(decode(status: 403), .failure(.unauthorized))
        XCTAssertEqual(decode(status: 429), .failure(.tooManyRequests))
        XCTAssertEqual(decode(status: 500), .failure(.server(status: 500)))
        XCTAssertEqual(decode(error: URLError(.notConnectedToInternet)), .failure(.offline))
        XCTAssertEqual(decode(error: URLError(.timedOut)), .failure(.failed))
    }

    private func decode(status: Int = 0, body: String = "", error: Error? = nil) -> Result<[Int], NetworkError> {
        let response = HTTPURLResponse(url: URL(string: "https://example.com")!, statusCode: status,
                                       httpVersion: nil, headerFields: nil)
        return HTTPClient.decode(data: Data(body.utf8), response: response, error: error)
    }

    // MARK: History

    func testHistoryIsNewestFirstWithoutRepeatsAndLimited() throws {
        let suite = "SearchHistoryTests"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }

        let store = SearchHistoryStore(defaults: defaults)
        XCTAssertEqual(store.searches, [])
        store.add("fish")
        store.add("rice")
        store.add("Fish")
        XCTAssertEqual(store.searches, ["Fish", "rice"])

        (0..<15).forEach { store.add("search \($0)") }
        XCTAssertEqual(store.searches.count, SearchHistoryStore.limit)
        XCTAssertEqual(store.searches.first, "search 14")
    }
}

private final class HTTPClientMock: HTTPClientProtocol {
    private(set) var requests: [URLRequest] = []

    func send<Response: Decodable>(_ request: URLRequest,
                                   completion: @escaping (Result<Response, NetworkError>) -> Void) -> Cancellable {
        requests.append(request)
        return RequestSpy()
    }
}
