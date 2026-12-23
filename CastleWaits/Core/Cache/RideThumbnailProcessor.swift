import Foundation
#if canImport(ImageIO)
import ImageIO
import UniformTypeIdentifiers
#endif

struct RideThumbnailProcessor: RideThumbnailProcessing {
    func downsample(_ data: Data, maxPixelSize: Int) -> Data {
        #if canImport(ImageIO)
        return downsampleWithImageIO(data, maxPixelSize: maxPixelSize) ?? data
        #else
        return data
        #endif
    }

    #if canImport(ImageIO)
    private func downsampleWithImageIO(_ data: Data, maxPixelSize: Int) -> Data? {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions) else {
            return nil
        }
        let thumbnailOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions as CFDictionary) else {
            return nil
        }

        let encoded = NSMutableData()
        let jpegType = UTType.jpeg.identifier as CFString
        guard let destination = CGImageDestinationCreateWithData(encoded, jpegType, 1, nil) else {
            return nil
        }
        let properties = [kCGImageDestinationLossyCompressionQuality: 0.82] as CFDictionary
        CGImageDestinationAddImage(destination, image, properties)
        guard CGImageDestinationFinalize(destination) else { return nil }
        let result = encoded as Data
        return result.isEmpty ? nil : result
    }
    #endif
}
