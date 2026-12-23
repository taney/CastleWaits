import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

enum APIClientError: Error, LocalizedError, Sendable {
    case invalidURL
    case httpStatus(Int)
    case emptyBody
    case rateLimited(retryAfter: Int?)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .httpStatus(let code): return "HTTP \(code)"
        case .emptyBody: return "Empty response"
        case .rateLimited: return "Rate limited"
        }
    }
}

struct CachedHTTPResponse: Sendable {
    var data: Data
    var etag: String?
    var fetchedAt: Date
}

actor APIClient {
    static let shared = APIClient()

    private let session: URLSession
    private let cacheDirectory: URL?
    private var memoryCache: [String: CachedHTTPResponse] = [:]
    private let decoder: JSONDecoder

    init(session: URLSession = .shared, cacheDirectory: URL? = nil) {
        self.session = session
        self.cacheDirectory = cacheDirectory
        self.decoder = JSONDecoder()
    }

    func fetchDestinations() async throws -> DestinationsResponse {
        try await getJSON(DestinationsResponse.self, url: URL(string: "https://api.themeparks.wiki/v1/destinations")!)
    }

    func fetchThemeParksLive(entityID: String) async throws -> EntityLiveResponse {
        let url = URL(string: "https://api.themeparks.wiki/v1/entity/\(entityID)/live?entityType=ATTRACTION")!
        return try await getJSON(EntityLiveResponse.self, url: url)
    }

    func fetchThemeParksChildren(entityID: String) async throws -> EntityChildrenResponse {
        let url = URL(string: "https://api.themeparks.wiki/v1/entity/\(entityID)/children")!
        return try await getJSON(EntityChildrenResponse.self, url: url)
    }

    func fetchThemeParksSchedule(entityID: String) async throws -> EntityScheduleResponse {
        let url = URL(string: "https://api.themeparks.wiki/v1/entity/\(entityID)/schedule")!
        return try await getJSON(EntityScheduleResponse.self, url: url)
    }

    func fetchQueueTimes(parkID: Int) async throws -> QueueTimesResponse {
        let url = URL(string: "https://queue-times.com/parks/\(parkID)/queue_times.json")!
        return try await getJSON(QueueTimesResponse.self, url: url)
    }

    func fetchWikipediaSummary(title: String) async throws -> WikipediaSummary {
        guard let url = ImageCatalog.wikipediaSummaryURL(for: title) else {
            throw APIClientError.invalidURL
        }
        return try await getJSON(WikipediaSummary.self, url: url, userAgent: RideThumbnailCacheConfig.userAgent)
    }

    func getJSON<T: Decodable>(_ type: T.Type, url: URL, userAgent: String? = nil) async throws -> T {
        let data = try await getData(url: url, userAgent: userAgent)
        return try decoder.decode(T.self, from: data)
    }

    func getData(url: URL, userAgent: String? = nil) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(userAgent ?? "CastleWaits/1.1.0 (iOS wait times)", forHTTPHeaderField: "User-Agent")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        if memoryCache[url.absoluteString] == nil {
            _ = loadPersisted(url: url)
        }
        if let cached = memoryCache[url.absoluteString], let etag = cached.etag {
            request.setValue(etag, forHTTPHeaderField: "If-None-Match")
        }

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw APIClientError.emptyBody
        }

        if http.statusCode == 304 {
            if let cached = memoryCache[url.absoluteString] ?? loadPersisted(url: url) {
                memoryCache[url.absoluteString] = CachedHTTPResponse(
                    data: cached.data,
                    etag: cached.etag,
                    fetchedAt: Date()
                )
                return cached.data
            }
            throw APIClientError.emptyBody
        }
        if http.statusCode == 429 {
            let retry = http.value(forHTTPHeaderField: "Retry-After").flatMap(Int.init)
            throw APIClientError.rateLimited(retryAfter: retry)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw APIClientError.httpStatus(http.statusCode)
        }
        guard !data.isEmpty else { throw APIClientError.emptyBody }

        let etag = http.value(forHTTPHeaderField: "ETag")
        memoryCache[url.absoluteString] = CachedHTTPResponse(data: data, etag: etag, fetchedAt: Date())
        persistCache(url: url, data: data, etag: etag)
        return data
    }

    func cachedData(for url: URL) -> Data? {
        if let memory = memoryCache[url.absoluteString] { return memory.data }
        return loadPersisted(url: url)?.data
    }

    private func persistCache(url: URL, data: Data, etag: String?) {
        guard let folder = cacheFolder() else { return }
        let key = cacheKey(for: url)
        try? data.write(to: folder.appendingPathComponent("\(key).json"), options: .atomic)
        let etagURL = folder.appendingPathComponent("\(key).etag")
        if let etag {
            try? etag.data(using: .utf8)?.write(to: etagURL, options: .atomic)
        } else {
            try? FileManager.default.removeItem(at: etagURL)
        }
    }

    private func loadPersisted(url: URL) -> CachedHTTPResponse? {
        guard let folder = cacheFolder() else { return nil }
        let key = cacheKey(for: url)
        let dataURL = folder.appendingPathComponent("\(key).json")
        guard let data = try? Data(contentsOf: dataURL) else { return nil }
        let etagURL = folder.appendingPathComponent("\(key).etag")
        let etag = (try? String(contentsOf: etagURL, encoding: .utf8))
        let cached = CachedHTTPResponse(data: data, etag: etag, fetchedAt: Date())
        memoryCache[url.absoluteString] = cached
        return cached
    }

    private func cacheFolder() -> URL? {
        if let cacheDirectory {
            try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
            return cacheDirectory
        }
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
        guard let folder = base?.appendingPathComponent("CastleWaitsHTTP", isDirectory: true) else { return nil }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func cacheKey(for url: URL) -> String {
        String(url.absoluteString.utf8.reduce(into: UInt64(5381)) { hash, byte in
            hash = ((hash << 5) &+ hash) &+ UInt64(byte)
        })
    }
}

struct WikipediaSummary: Codable, Sendable {
    var title: String?
    var thumbnail: WikipediaImage?
    var originalimage: WikipediaImage?
}

struct WikipediaImage: Codable, Sendable {
    var source: String?
    var width: Int?
    var height: Int?
}
