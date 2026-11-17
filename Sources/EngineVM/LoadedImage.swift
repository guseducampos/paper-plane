import CoreGraphics
import Foundation
import ImageIO

public let maximumLoadedImageSide = 4096
public let maximumLoadedImagePixels = 16_777_216

public struct LoadedImage: @unchecked Sendable {
    public let image: CGImage
}

public func decodedProgramImage(_ data: Data) -> LoadedImage? {
    guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
          CGImageSourceGetCount(source) > 0,
          let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
          let width = properties[kCGImagePropertyPixelWidth] as? Int, let height = properties[kCGImagePropertyPixelHeight] as? Int,
          width > 0, height > 0, width <= maximumLoadedImageSide, height <= maximumLoadedImageSide,
          width * height <= maximumLoadedImagePixels else { return nil }
    let options: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceShouldCacheImmediately: true,
        kCGImageSourceThumbnailMaxPixelSize: max(width, height),
    ]
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary).map(LoadedImage.init)
}
