import Foundation

enum NetworkError: Error, Equatable {
    case missingCredentials
    case offline
    case unauthorized
    case tooManyRequests
    case server(status: Int)
    case invalidResponse
    case failed
}

protocol HTTPClientProtocol {
    /// Sends the request and decodes its JSON answer.
    /// `completion` runs on the main thread, and never after `cancel()`.
    func send<Response: Decodable>(_ request: URLRequest,
                                   completion: @escaping (Result<Response, NetworkError>) -> Void) -> Cancellable
}

final class HTTPClient: HTTPClientProtocol {
    private let session: URLSession

    init(session: URLSession = HTTPClient.makeSession()) {
        self.session = session
    }

    /// Keeps nothing on disk: request addresses contain the API key, and Edamam limits what may be stored.
    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }

    func send<Response: Decodable>(_ request: URLRequest,
                                   completion: @escaping (Result<Response, NetworkError>) -> Void) -> Cancellable {
        let handle = RequestHandle()
        handle.task = session.dataTask(with: request) { data, response, error in
            let result: Result<Response, NetworkError> = Self.decode(data: data, response: response, error: error)
            DispatchQueue.main.async {
                guard !handle.isCancelled else { return }
                completion(result)
            }
        }
        handle.task?.resume()
        return handle
    }

    static func decode<Response: Decodable>(data: Data?,
                                            response: URLResponse?,
                                            error: Error?) -> Result<Response, NetworkError> {
        if let error = error {
            return .failure(networkError(for: error))
        }
        guard let status = (response as? HTTPURLResponse)?.statusCode else {
            return .failure(.invalidResponse)
        }
        switch status {
        case 200..<300:
            guard let data = data, let value = try? JSONDecoder().decode(Response.self, from: data) else {
                return .failure(.invalidResponse)
            }
            return .success(value)
        case 401, 403:
            return .failure(.unauthorized)
        case 429:
            return .failure(.tooManyRequests)
        default:
            return .failure(.server(status: status))
        }
    }

    private static func networkError(for error: Error) -> NetworkError {
        switch (error as? URLError)?.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
            return .offline
        default:
            return .failed
        }
    }
}

/// Used from the main thread only.
private final class RequestHandle: Cancellable {
    var task: URLSessionDataTask?
    private(set) var isCancelled = false

    func cancel() {
        isCancelled = true
        task?.cancel()
    }
}
