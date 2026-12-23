import Foundation

enum RideThumbnailCacheConfig {
    static let userAgent = "CastleWaits/1.1.0 (https://github.com/taney/CastleWaits)"
    static let folderName = "RideThumbnails"
    static let urlMapFileName = "url-map.json"
    static let imageIndexFileName = "image-index.json"
    static let maxPixelSize = 320
    static let maxConcurrentRequests = 4
    static let imageTTL: TimeInterval = 30 * 24 * 60 * 60
    static let negativeTTL: TimeInterval = 7 * 24 * 60 * 60
    static let memoryCountLimit = 200
}

struct RideThumbnailCacheStats: Equatable, Sendable {
    var imageCount: Int
    var totalBytes: Int64

    static let empty = RideThumbnailCacheStats(imageCount: 0, totalBytes: 0)

    var summary: String {
        let noun = imageCount == 1 ? "image" : "images"
        return "\(imageCount) \(noun) · \(Self.formatBytes(totalBytes))"
    }

    static func formatBytes(_ bytes: Int64) -> String {
        let value = Double(max(bytes, 0))
        if value < 1024 {
            return "\(Int(value)) B"
        }
        if value < 1024 * 1024 {
            return String(format: "%.1f KB", value / 1024)
        }
        return String(format: "%.1f MB", value / (1024 * 1024))
    }
}

struct RideThumbnailURLRecord: Codable, Equatable, Sendable {
    var url: String?
    var resolvedAt: Date
    var missing: Bool
}

struct RideThumbnailURLMap: Codable, Equatable, Sendable {
    var entries: [String: RideThumbnailURLRecord]

    static let empty = RideThumbnailURLMap(entries: [:])
}

struct RideThumbnailImageRecord: Codable, Equatable, Sendable {
    var fileName: String
    var cachedAt: Date
    var byteCount: Int
}

struct RideThumbnailImageIndex: Codable, Equatable, Sendable {
    var entries: [String: RideThumbnailImageRecord]

    static let empty = RideThumbnailImageIndex(entries: [:])
}

protocol RideThumbnailNetworking: Sendable {
    func wikipediaSummary(title: String) async throws -> WikipediaSummary
    func imageData(from url: URL) async throws -> Data
}

protocol RideThumbnailProcessing: Sendable {
    func downsample(_ data: Data, maxPixelSize: Int) -> Data
}

struct PassthroughThumbnailProcessor: RideThumbnailProcessing {
    func downsample(_ data: Data, maxPixelSize: Int) -> Data { data }
}
