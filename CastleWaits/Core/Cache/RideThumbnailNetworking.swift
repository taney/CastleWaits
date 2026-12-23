import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

actor RideThumbnailRequestGate {
    let maxConcurrent: Int
    private var inFlight = 0
    private var waiters: [CheckedContinuation<Void, Never>] = []

    init(maxConcurrent: Int = RideThumbnailCacheConfig.maxConcurrentRequests) {
        self.maxConcurrent = max(1, maxConcurrent)
    }

    func acquire() async {
        if inFlight < maxConcurrent {
            inFlight += 1
            return
        }
        await withCheckedContinuation { continuation in
            waiters.append(continuation)
        }
    }

    func release() {
        if waiters.isEmpty {
            inFlight = max(0, inFlight - 1)
        } else {
            let next = waiters.removeFirst()
            next.resume()
        }
    }

    func withPermit<T: Sendable>(_ work: @Sendable () async throws -> T) async rethrows -> T {
        await acquire()
        do {
            let value = try await work()
            release()
            return value
        } catch {
            release()
            throw error
        }
    }
}

struct LiveRideThumbnailNetworking: RideThumbnailNetworking {
    var session: URLSession
    var userAgent: String
    var gate: RideThumbnailRequestGate

    init(
        session: URLSession = .shared,
        userAgent: String = RideThumbnailCacheConfig.userAgent,
        gate: RideThumbnailRequestGate = RideThumbnailRequestGate()
    ) {
        self.session = session
        self.userAgent = userAgent
        self.gate = gate
    }

    func wikipediaSummary(title: String) async throws -> WikipediaSummary {
        guard let url = ImageCatalog.wikipediaSummaryURL(for: title) else {
            throw APIClientError.invalidURL
        }
        let data = try await gatedGET(url: url, accept: "application/json")
        return try JSONDecoder().decode(WikipediaSummary.self, from: data)
    }

    func imageData(from url: URL) async throws -> Data {
        try await gatedGET(url: url, accept: "image/*,*/*;q=0.8")
    }

    private func gatedGET(url: URL, accept: String) async throws -> Data {
        try await gate.withPermit {
            try await get(url: url, accept: accept, allowRetry: true)
        }
    }

    private func get(url: URL, accept: String, allowRetry: Bool) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(accept, forHTTPHeaderField: "Accept")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw APIClientError.emptyBody
        }
        if http.statusCode == 429 {
            let retryAfter = http.value(forHTTPHeaderField: "Retry-After").flatMap(Int.init)
            if allowRetry {
                let delay = UInt64(min(max(retryAfter ?? 1, 1), 8)) * 1_000_000_000
                try await Task.sleep(nanoseconds: delay)
                return try await get(url: url, accept: accept, allowRetry: false)
            }
            throw APIClientError.rateLimited(retryAfter: retryAfter)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw APIClientError.httpStatus(http.statusCode)
        }
        guard !data.isEmpty else { throw APIClientError.emptyBody }
        return data
    }
}
