import CoreGraphics
import Foundation
import ImageIO

public let maximumLoadedImageSide = 4096
public let maximumLoadedImagePixels = 16_777_216

public let decodedImageBytesPerPixel = 4

public final class DecodedImageCharge: @unchecked Sendable {
    public let bytes: Int
    private let refund: @Sendable (Int) -> Void

    public init(bytes: Int, refund: @escaping @Sendable (Int) -> Void) {
        self.bytes = bytes
        self.refund = refund
    }

    deinit {
        refund(bytes)
    }
}

public struct LoadedImage: @unchecked Sendable {
    public let image: CGImage
    public var charge: DecodedImageCharge?

    public init(image: CGImage, charge: DecodedImageCharge? = nil) {
        self.image = image
        self.charge = charge
    }
}

public func decodedProgramImage(_ data: Data, budget: DecodedImageBudget? = nil) -> LoadedImage? {
    guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
          CGImageSourceGetCount(source) > 0,
          let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
          let width = properties[kCGImagePropertyPixelWidth] as? Int, let height = properties[kCGImagePropertyPixelHeight] as? Int,
          width > 0, height > 0, width <= maximumLoadedImageSide, height <= maximumLoadedImageSide,
          width * height <= maximumLoadedImagePixels else { return nil }
    let bytesPerPixel = decodedBytesPerPixel(depth: properties[kCGImagePropertyDepth] as? Int)
    let rowBytes = paddedRowBytes(width * bytesPerPixel)
    let held = budget?.charge(rowBytes * height)
    if budget != nil, held == nil { return nil }
    let options: [CFString: Any] = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceShouldCacheImmediately: true,
        kCGImageSourceThumbnailMaxPixelSize: max(width, height),
    ]
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
          image.bitsPerPixel <= bytesPerPixel * 8, image.bytesPerRow <= rowBytes else { return nil }
    return LoadedImage(image: image, charge: held)
}

private let decodedRowAlignment = 64

private func paddedRowBytes(_ bytes: Int) -> Int {
    (bytes + decodedRowAlignment - 1) / decodedRowAlignment * decodedRowAlignment
}

private func decodedBytesPerPixel(depth: Int?) -> Int {
    guard let depth, depth > 8 else { return decodedImageBytesPerPixel }
    return decodedImageBytesPerPixel * 2
}

public final class DecodedImageBudget: @unchecked Sendable {
    private let lock = NSLock()
    private let limit: Int
    private var used = 0

    public init(limit: Int) {
        self.limit = limit
    }

    public var usedBytes: Int { lock.withLock { used } }

    public func charge(_ bytes: Int) -> DecodedImageCharge? {
        let admitted = lock.withLock {
            guard bytes <= limit - used else { return false }
            used += bytes
            return true
        }
        guard admitted else { return nil }
        return DecodedImageCharge(bytes: bytes) { [weak self] refunded in
            self?.lock.withLock { self?.used -= refunded }
        }
    }
}
