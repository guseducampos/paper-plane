import CoreGraphics
import Foundation
import ImageIO

struct PixelImage {
    let width: Int
    let height: Int
    let bytes: [UInt8]

    init?(path: String) {
        guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        width = image.width
        height = image.height
        var buffer = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = buffer.withUnsafeMutableBytes { raw -> Bool in
            guard let context = CGContext(
                data: raw.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        guard drawn else { return nil }
        bytes = buffer
    }

    func differingPixels(from other: PixelImage, ignoringTopRows ignored: Int) -> (count: Int, box: String)? {
        guard width == other.width, height == other.height else { return nil }
        var count = 0
        var minX = width, minY = height, maxX = -1, maxY = -1
        for row in min(ignored, height)..<height {
            let start = row * width * 4
            for column in 0..<width where bytes[start + column * 4..<start + column * 4 + 4] != other.bytes[start + column * 4..<start + column * 4 + 4] {
                count += 1
                minX = min(minX, column)
                maxX = max(maxX, column)
                minY = min(minY, row)
                maxY = max(maxY, row)
            }
        }
        return (count, "x \(minX)-\(maxX), y \(minY)-\(maxY)")
    }
}

func compareImages(_ first: String, _ second: String, ignoringTopRows ignored: Int) -> Int32 {
    guard let a = PixelImage(path: first), let b = PixelImage(path: second) else {
        printError("cannot read \(first) or \(second)")
        return 2
    }
    guard let (count, box) = a.differingPixels(from: b, ignoringTopRows: ignored) else {
        print("sizes differ: \(a.width)x\(a.height) and \(b.width)x\(b.height)")
        return 1
    }
    print(count == 0 ? "identical" : "\(count) pixels differ in \(box)")
    return count == 0 ? 0 : 1
}
