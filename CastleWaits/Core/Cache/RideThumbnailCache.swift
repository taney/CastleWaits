import Foundation

actor RideThumbnailCache {
    static let shared = RideThumbnailCache()

    private let directory: URL
    private let networking: any RideThumbnailNetworking
    private let processor: any RideThumbnailProcessing
    private let memory: RideThumbnailMemoryStore
    private let imageTTL: TimeInterval
    private let negativeTTL: TimeInterval
    private let maxPixelSize: Int
    private let now: @Sendable () -> Date
    private let fileManager: FileManager

    private var urlMap: RideThumbnailURLMap
    private var imageIndex: RideThumbnailImageIndex
    private var loadedFromDisk = false
    private var inFlightImages: [String: Task<Data?, Never>] = [:]
    private var inFlightResolves: [String: Task<URL?, Never>] = [:]

    init(
        directory: URL = RideThumbnailCache.defaultDirectory(),
        networking: any RideThumbnailNetworking = LiveRideThumbnailNetworking(),
        processor: any RideThumbnailProcessing = RideThumbnailProcessor(),
        memory: RideThumbnailMemoryStore = .shared,
        imageTTL: TimeInterval = RideThumbnailCacheConfig.imageTTL,
        negativeTTL: TimeInterval = RideThumbnailCacheConfig.negativeTTL,
        maxPixelSize: Int = RideThumbnailCacheConfig.maxPixelSize,
        now: @escaping @Sendable () -> Date = { Date() },
        fileManager: FileManager = .default
    ) {
        self.directory = directory
        self.networking = networking
        self.processor = processor
        self.memory = memory
        self.imageTTL = imageTTL
        self.negativeTTL = negativeTTL
        self.maxPixelSize = maxPixelSize
        self.now = now
        self.fileManager = fileManager
        self.urlMap = .empty
        self.imageIndex = .empty
    }

    static func defaultDirectory() -> URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent(RideThumbnailCacheConfig.folderName, isDirectory: true)
    }

    nonisolated func memoryData(for ride: Ride) -> Data? {
        memory.data(for: ride.matchKey)
    }

    func imageData(for ride: Ride) async -> Data? {
        await prepare()
        let key = ride.matchKey

        if let cached = memory.data(for: key) {
            return cached
        }

        if let disk = loadFreshDiskImage(for: key) {
            memory.store(disk, for: key)
            return disk
        }

        if let existing = inFlightImages[key] {
            return await existing.value
        }

        let stale = loadDiskImage(for: key)
        let task = Task<Data?, Never> {
            await self.fetchAndStore(ride: ride, staleFallback: stale)
        }
        inFlightImages[key] = task
        let result = await task.value
        inFlightImages[key] = nil
        return result
    }

    func stats() async -> RideThumbnailCacheStats {
        await prepare()
        var count = 0
        var bytes: Int64 = 0
        for (key, record) in imageIndex.entries {
            let url = fileURL(forFileName: record.fileName)
            if fileManager.fileExists(atPath: url.path) {
                count += 1
                bytes += Int64(record.byteCount)
            } else {
                imageIndex.entries.removeValue(forKey: key)
            }
        }
        persistImageIndex()
        return RideThumbnailCacheStats(imageCount: count, totalBytes: bytes)
    }

    func clear() async {
        await prepare()
        inFlightImages.values.forEach { $0.cancel() }
        inFlightResolves.values.forEach { $0.cancel() }
        inFlightImages.removeAll()
        inFlightResolves.removeAll()
        memory.removeAll()
        urlMap = .empty
        imageIndex = .empty
        if fileManager.fileExists(atPath: directory.path) {
            try? fileManager.removeItem(at: directory)
        }
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        persistURLMap()
        persistImageIndex()
    }

    func persistedURLMap() async -> RideThumbnailURLMap {
        await prepare()
        return urlMap
    }

    func debugInFlightCount() -> Int {
        inFlightImages.count
    }

    private func fetchAndStore(ride: Ride, staleFallback: Data?) async -> Data? {
        let key = ride.matchKey
        guard let url = await resolveURL(for: ride) else {
            return staleFallback
        }
        do {
            try Task.checkCancellation()
            let downloaded = try await networking.imageData(from: url)
            try Task.checkCancellation()
            let processed = processor.downsample(downloaded, maxPixelSize: maxPixelSize)
            guard !processed.isEmpty else { return staleFallback }
            memory.store(processed, for: key)
            saveDiskImage(processed, for: key)
            return processed
        } catch {
            if let staleFallback {
                memory.store(staleFallback, for: key)
                return staleFallback
            }
            return nil
        }
    }

    private func resolveURL(for ride: Ride) async -> URL? {
        let key = ride.matchKey
        if let record = urlMap.entries[key] {
            if record.missing {
                if now().timeIntervalSince(record.resolvedAt) < negativeTTL {
                    return nil
                }
            } else if let raw = record.url, let url = URL(string: raw) {
                return url
            }
        }

        if let existing = inFlightResolves[key] {
            return await existing.value
        }

        let task = Task<URL?, Never> {
            await self.lookupURL(for: ride)
        }
        inFlightResolves[key] = task
        let result = await task.value
        inFlightResolves[key] = nil
        return result
    }

    private func lookupURL(for ride: Ride) async -> URL? {
        let key = ride.matchKey
        if let title = ride.wikipediaTitle, !title.isEmpty {
            do {
                let summary = try await networking.wikipediaSummary(title: title)
                if let source = summary.thumbnail?.source ?? summary.originalimage?.source,
                   let url = URL(string: source) {
                    storeURL(url, for: key, missing: false)
                    return url
                }
            } catch {
                if let fallback = ride.fallbackImageURL {
                    storeURL(fallback, for: key, missing: false)
                    return fallback
                }
                return nil
            }
        }

        if let fallback = ride.fallbackImageURL {
            storeURL(fallback, for: key, missing: false)
            return fallback
        }

        storeMissing(for: key)
        return nil
    }

    private func storeURL(_ url: URL, for key: String, missing: Bool) {
        urlMap.entries[key] = RideThumbnailURLRecord(url: url.absoluteString, resolvedAt: now(), missing: missing)
        persistURLMap()
    }

    private func storeMissing(for key: String) {
        urlMap.entries[key] = RideThumbnailURLRecord(url: nil, resolvedAt: now(), missing: true)
        persistURLMap()
    }

    private func prepare() async {
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        guard !loadedFromDisk else { return }
        loadedFromDisk = true
        urlMap = loadJSON(RideThumbnailURLMap.self, fileName: RideThumbnailCacheConfig.urlMapFileName) ?? .empty
        imageIndex = loadJSON(RideThumbnailImageIndex.self, fileName: RideThumbnailCacheConfig.imageIndexFileName) ?? .empty
        migrateLegacyCacheIfNeeded()
    }

    private func loadFreshDiskImage(for key: String) -> Data? {
        guard let record = imageIndex.entries[key] else { return nil }
        guard now().timeIntervalSince(record.cachedAt) < imageTTL else { return nil }
        return loadDiskImage(for: key)
    }

    private func loadDiskImage(for key: String) -> Data? {
        let fileName = imageIndex.entries[key]?.fileName ?? diskFileName(for: key)
        let url = fileURL(forFileName: fileName)
        guard let data = try? Data(contentsOf: url), !data.isEmpty else { return nil }
        return data
    }

    private func saveDiskImage(_ data: Data, for key: String) {
        let fileName = diskFileName(for: key)
        let url = fileURL(forFileName: fileName)
        do {
            try data.write(to: url, options: .atomic)
            imageIndex.entries[key] = RideThumbnailImageRecord(
                fileName: fileName,
                cachedAt: now(),
                byteCount: data.count
            )
            persistImageIndex()
        } catch {
            return
        }
    }

    private func diskFileName(for key: String) -> String {
        "\(RideThumbnailHash.sha256Hex(key)).img"
    }

    private func fileURL(forFileName fileName: String) -> URL {
        directory.appendingPathComponent(fileName)
    }

    private func persistURLMap() {
        saveJSON(urlMap, fileName: RideThumbnailCacheConfig.urlMapFileName)
    }

    private func persistImageIndex() {
        saveJSON(imageIndex, fileName: RideThumbnailCacheConfig.imageIndexFileName)
    }

    private func loadJSON<T: Decodable>(_ type: T.Type, fileName: String) -> T? {
        let url = directory.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(T.self, from: data)
    }

    private func saveJSON<T: Encodable>(_ value: T, fileName: String) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(value) else { return }
        try? data.write(to: directory.appendingPathComponent(fileName), options: .atomic)
    }

    /// Bring forward thumbnails written by the previous `CastleWaitsThumbs` cache.
    private func migrateLegacyCacheIfNeeded() {
        let parent = directory.deletingLastPathComponent()
        let legacy = parent.appendingPathComponent("CastleWaitsThumbs", isDirectory: true)
        guard fileManager.fileExists(atPath: legacy.path) else { return }
        guard let files = try? fileManager.contentsOfDirectory(at: legacy, includingPropertiesForKeys: nil) else { return }
        for file in files where file.pathExtension == "img" {
            let legacyKey = file.deletingPathExtension().lastPathComponent
                .replacingOccurrences(of: "_", with: "|")
            // Legacy names replaced both "/" and "|" with "_"; keep the sanitized stem as a fallback key.
            let keyCandidates = [legacyKey, file.deletingPathExtension().lastPathComponent]
            guard let data = try? Data(contentsOf: file), !data.isEmpty else { continue }
            for key in keyCandidates where imageIndex.entries[key] == nil {
                let processed = processor.downsample(data, maxPixelSize: maxPixelSize)
                saveDiskImage(processed, for: key)
                break
            }
        }
    }
}
