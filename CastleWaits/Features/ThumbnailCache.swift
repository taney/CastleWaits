import Foundation
#if canImport(UIKit)
import UIKit
#endif
import SwiftUI

#if canImport(UIKit)
/// Front-most decoded image cache so rows and the detail sheet can paint immediately.
final class RideThumbnailUIImageStore: @unchecked Sendable {
    static let shared = RideThumbnailUIImageStore()

    private let cache = NSCache<NSString, UIImage>()

    init(countLimit: Int = RideThumbnailCacheConfig.memoryCountLimit) {
        cache.countLimit = countLimit
        cache.name = "CastleWaits.RideThumbnailImages"
    }

    func image(for key: String) -> UIImage? {
        cache.object(forKey: key as NSString)
    }

    func store(_ image: UIImage, for key: String) {
        cache.setObject(image, forKey: key as NSString)
    }

    func removeAll() {
        cache.removeAllObjects()
    }
}
#endif

enum ThumbnailCache {
    static func cachedUIImage(for ride: Ride) -> UIImage? {
        #if canImport(UIKit)
        if let image = RideThumbnailUIImageStore.shared.image(for: ride.matchKey) {
            return image
        }
        if let data = RideThumbnailCache.shared.memoryData(for: ride),
           let image = UIImage(data: data) {
            RideThumbnailUIImageStore.shared.store(image, for: ride.matchKey)
            return image
        }
        return nil
        #else
        return nil
        #endif
    }

    static func uiImage(for ride: Ride) async -> UIImage? {
        #if canImport(UIKit)
        if let cached = cachedUIImage(for: ride) {
            return cached
        }
        guard let data = await RideThumbnailCache.shared.imageData(for: ride),
              let image = UIImage(data: data) else {
            return nil
        }
        RideThumbnailUIImageStore.shared.store(image, for: ride.matchKey)
        return image
        #else
        return nil
        #endif
    }

    static func stats() async -> RideThumbnailCacheStats {
        await RideThumbnailCache.shared.stats()
    }

    static func clear() async {
        await RideThumbnailCache.shared.clear()
        #if canImport(UIKit)
        RideThumbnailUIImageStore.shared.removeAll()
        #endif
        RideThumbnailMemoryStore.shared.removeAll()
        NotificationCenter.default.post(name: .rideThumbnailCacheDidClear, object: nil)
    }
}

struct RideThumbnailView: View {
    var ride: Ride
    var size: CGFloat
    var fillsWidth: Bool = false
    @Environment(\.castleTheme) private var theme
    @State private var image: Image?

    init(ride: Ride, size: CGFloat, fillsWidth: Bool = false) {
        self.ride = ride
        self.size = size
        self.fillsWidth = fillsWidth
        #if canImport(UIKit)
        if let cached = ThumbnailCache.cachedUIImage(for: ride) {
            _image = State(initialValue: Image(uiImage: cached))
        }
        #endif
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: fillsWidth ? 24 : size * 0.22, style: .continuous)
                .fill(theme.surfaceElevated)
            if let image {
                image
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: placeholderSymbol)
                    .font(.system(size: size * 0.38, weight: .semibold))
                    .foregroundStyle(theme.accentSoft)
            }
        }
        .frame(width: fillsWidth ? nil : size, height: size)
        .frame(maxWidth: fillsWidth ? .infinity : nil)
        .clipShape(RoundedRectangle(cornerRadius: fillsWidth ? 24 : size * 0.22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: fillsWidth ? 24 : size * 0.22, style: .continuous)
                .stroke(theme.stroke, lineWidth: 1)
        )
        .task(id: ride.matchKey) {
            await load()
        }
        .onReceive(NotificationCenter.default.publisher(for: .rideThumbnailCacheDidClear)) { _ in
            image = nil
            Task { await load() }
        }
    }

    private var placeholderSymbol: String {
        ride.park == .disneyland ? "building.columns.fill" : "ferris.wheel"
    }

    private func load() async {
        #if canImport(UIKit)
        if let cached = ThumbnailCache.cachedUIImage(for: ride) {
            image = Image(uiImage: cached)
        } else {
            image = nil
        }
        if let uiImage = await ThumbnailCache.uiImage(for: ride) {
            image = Image(uiImage: uiImage)
        }
        #endif
    }
}

extension Notification.Name {
    static let rideThumbnailCacheDidClear = Notification.Name("CastleWaits.rideThumbnailCacheDidClear")
}
