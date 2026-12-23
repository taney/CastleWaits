import XCTest
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
#if canImport(CastleWaitsCore)
@testable import CastleWaitsCore
#else
@testable import CastleWaits
#endif

final class APIClientCacheTests: XCTestCase {
    private var cacheDirectory: URL!

    override func setUpWithError() throws {
        StubURLProtocol.reset()
        cacheDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("APIClientCacheTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        StubURLProtocol.reset()
        if let cacheDirectory {
            try? FileManager.default.removeItem(at: cacheDirectory)
        }
    }

    func testConditionalGetSendsIfNoneMatchAndReusesBodyOn304() async throws {
        let url = URL(string: "https://example.test/live")!
        StubURLProtocol.handler = { request in
            if request.value(forHTTPHeaderField: "If-None-Match") == "\"v1\"" {
                return (304, ["ETag": "\"v1\""], Data())
            }
            return (200, ["ETag": "\"v1\""], Data("{\"wait\":25}".utf8))
        }

        let client = APIClient(session: StubURLProtocol.session(), cacheDirectory: cacheDirectory)
        let first = try await client.getData(url: url)
        XCTAssertEqual(String(data: first, encoding: .utf8), "{\"wait\":25}")
        XCTAssertNil(StubURLProtocol.lastRequest?.value(forHTTPHeaderField: "If-None-Match"))
        XCTAssertEqual(
            StubURLProtocol.lastRequest?.value(forHTTPHeaderField: "User-Agent"),
            "CastleWaits/1.1.0 (iOS wait times)"
        )

        let second = try await client.getData(url: url)
        XCTAssertEqual(String(data: second, encoding: .utf8), "{\"wait\":25}")
        XCTAssertEqual(StubURLProtocol.lastRequest?.value(forHTTPHeaderField: "If-None-Match"), "\"v1\"")
        XCTAssertEqual(StubURLProtocol.requests.count, 2)
    }

    func testRelaunchLoadsPersistedETagAndStillHitsTheNetwork() async throws {
        let url = URL(string: "https://example.test/queue")!
        StubURLProtocol.handler = { request in
            if request.value(forHTTPHeaderField: "If-None-Match") == "\"persisted\"" {
                return (304, ["ETag": "\"persisted\""], Data())
            }
            return (200, ["ETag": "\"persisted\""], Data("{\"wait\":40}".utf8))
        }

        let firstClient = APIClient(session: StubURLProtocol.session(), cacheDirectory: cacheDirectory)
        _ = try await firstClient.getData(url: url)

        let relaunched = APIClient(session: StubURLProtocol.session(), cacheDirectory: cacheDirectory)
        let body = try await relaunched.getData(url: url)
        XCTAssertEqual(String(data: body, encoding: .utf8), "{\"wait\":40}")
        XCTAssertEqual(StubURLProtocol.lastRequest?.value(forHTTPHeaderField: "If-None-Match"), "\"persisted\"")
        XCTAssertEqual(StubURLProtocol.requests.count, 2)
    }

    func testFresh200UpdatesCachedBodyAndETag() async throws {
        let url = URL(string: "https://example.test/schedule")!
        var version = 1
        StubURLProtocol.handler = { request in
            if version == 1 {
                return (200, ["ETag": "\"one\""], Data("{\"open\":true}".utf8))
            }
            XCTAssertEqual(request.value(forHTTPHeaderField: "If-None-Match"), "\"one\"")
            return (200, ["ETag": "\"two\""], Data("{\"open\":false}".utf8))
        }

        let client = APIClient(session: StubURLProtocol.session(), cacheDirectory: cacheDirectory)
        let first = try await client.getData(url: url)
        XCTAssertEqual(String(data: first, encoding: .utf8), "{\"open\":true}")

        version = 2
        let second = try await client.getData(url: url)
        XCTAssertEqual(String(data: second, encoding: .utf8), "{\"open\":false}")
        XCTAssertEqual(StubURLProtocol.requests.count, 2)
    }
}

private final class StubURLProtocol: URLProtocol {
    static var handler: ((URLRequest) -> (Int, [String: String], Data))?
    static var requests: [URLRequest] = []
    static var lastRequest: URLRequest?

    static func reset() {
        handler = nil
        requests = []
        lastRequest = nil
    }

    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.requests.append(request)
        Self.lastRequest = request
        guard let handler = Self.handler, let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        let (status, headers, data) = handler(request)
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        if !data.isEmpty {
            client?.urlProtocol(self, didLoad: data)
        }
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
