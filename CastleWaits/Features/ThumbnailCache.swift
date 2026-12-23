import Foundation
#if canImport(UIKit)
import UIKit
#endif
import SwiftUI

actor ThumbnailCache {
    static let shared = ThumbnailCache()

    private var memory: [String: Data] = [:]
    private var resolvedURL: [String: URL] = [:]

    func imageData(for ride: Ride) async -> Data? {
        let key = ride.matchKey
        if let cached = memory[key] { return cached }
        if let disk = loadDisk(key: key) {
            memory[key] = disk
            return disk
        }

        let url = await resolveURL(for: ride)
        guard let url else { return nil }
        do {
            var request = URLRequest(url: url)
            request.setValue("CastleWaits/1.0 (iOS; ride thumbnails)", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode), !data.isEmpty else {
                return nil
            }
            memory[key] = data
            saveDisk(key: key, data: data)
            return data
        } catch {
            return nil
        }
    }

    private func resolveURL(for ride: Ride) async -> URL? {
        if let cached = resolvedURL[ride.matchKey] { return cached }
        if let title = ride.wikipediaTitle {
            if let summary = try? await APIClient.shared.fetchWikipediaSummary(title: title) {
                if let source = summary.thumbnail?.source ?? summary.originalimage?.source,
                   let url = URL(string: source) {
                    resolvedURL[ride.matchKey] = url
                    return url
                }
            }
        }
        if let fallback = ride.fallbackImageURL {
            resolvedURL[ride.matchKey] = fallback
            return fallback
        }
        return nil
    }

    private func cacheFolder() -> URL? {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
        guard let folder = base?.appendingPathComponent("CastleWaitsThumbs", isDirectory: true) else { return nil }
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    private func fileURL(for key: String) -> URL? {
        let safe = key.replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "|", with: "_")
        return cacheFolder()?.appendingPathComponent("\(safe).img")
    }

    private func loadDisk(key: String) -> Data? {
        guard let url = fileURL(for: key) else { return nil }
        return try? Data(contentsOf: url)
    }

    private func saveDisk(key: String, data: Data) {
        guard let url = fileURL(for: key) else { return }
        try? data.write(to: url, options: .atomic)
    }
}

struct RideThumbnailView: View {
    var ride: Ride
    var size: CGFloat
    var fillsWidth: Bool = false
    @Environment(\.castleTheme) private var theme
    @State private var image: Image?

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
        .task(id: ride.id) {
            await load()
        }
    }

    private var placeholderSymbol: String {
        ride.park == .disneyland ? "building.columns.fill" : "ferris.wheel"
    }

    private func load() async {
        guard let data = await ThumbnailCache.shared.imageData(for: ride) else { return }
        #if canImport(UIKit)
        if let uiImage = UIImage(data: data) {
            image = Image(uiImage: uiImage)
        }
        #endif
    }
}
