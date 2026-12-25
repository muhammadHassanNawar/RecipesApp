import XCTest
@testable import RecipeFinder

/// Sends requests through a real `URLSession`, with the answers supplied by the test.
final class HTTPClientTests: XCTestCase {
    private var client: HTTPClient!
    private let request = URLRequest(url: URL(string: "https://example.com")!)

    override func setUp() {
        super.setUp()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        client = HTTPClient(session: URLSession(configuration: configuration))
    }

    override func tearDown() {
        client = nil
        super.tearDown()
    }

    private func send() -> Result<[Int], NetworkError>? {
        let answered = expectation(description: "answered")
        var received: Result<[Int], NetworkError>?
        _ = client.send(request) { (result: Result<[Int], NetworkError>) in
            XCTAssertTrue(Thread.isMainThread)
            received = result
            answered.fulfill()
        }
        wait(for: [answered], timeout: 5)
        return received
    }

    func testAnswersArriveDecodedOnTheMainThread() {
        StubURLProtocol.answer = .response(status: 200, body: "[1, 2]")
        XCTAssertEqual(send(), .success([1, 2]))
    }

    func testFailuresArriveOnTheMainThread() {
        StubURLProtocol.answer = .response(status: 429, body: "")
        XCTAssertEqual(send(), .failure(.tooManyRequests))
        StubURLProtocol.answer = .failure(URLError(.notConnectedToInternet))
        XCTAssertEqual(send(), .failure(.offline))
    }

    func testNothingArrivesAfterCancel() {
        StubURLProtocol.answer = .response(status: 200, body: "[1]")
        let answered = expectation(description: "answered")
        answered.isInverted = true
        let handle = client.send(request) { (_: Result<[Int], NetworkError>) in answered.fulfill() }
        handle.cancel()
        wait(for: [answered], timeout: 0.5)
    }

    func testResponsesAreNotStoredOnDisk() {
        XCTAssertNil(URLSession.withoutDiskCache().configuration.urlCache)
    }
}

private final class StubURLProtocol: URLProtocol {
    enum Answer {
        case response(status: Int, body: String)
        case failure(URLError)
    }

    static var answer = Answer.response(status: 200, body: "")

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        switch Self.answer {
        case .response(let status, let body):
            guard let url = request.url,
                  let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)
            else { return }
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(body.utf8))
            client?.urlProtocolDidFinishLoading(self)
        case .failure(let error):
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
