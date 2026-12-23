import Foundation

/// Thread-safe in-memory thumbnail bytes so list recycling can paint without an actor hop.
final class RideThumbnailMemoryStore: @unchecked Sendable {
    static let shared = RideThumbnailMemoryStore()

    private let cache = NSCache<NSString, NSData>()

    init(countLimit: Int = RideThumbnailCacheConfig.memoryCountLimit) {
        cache.countLimit = countLimit
        cache.name = "CastleWaits.RideThumbnails"
    }

    func data(for key: String) -> Data? {
        cache.object(forKey: key as NSString) as Data?
    }

    func store(_ data: Data, for key: String) {
        cache.setObject(data as NSData, forKey: key as NSString, cost: data.count)
    }

    func removeAll() {
        cache.removeAllObjects()
    }
}
