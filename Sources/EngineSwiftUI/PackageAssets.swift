import EngineBytecode
import EngineVM
import Foundation
import ImageIO
import Synchronization
import SwiftUI

@MainActor
func packageModuleResources(_ argument: ViewArgument?, _ tokens: RenderContext) -> ModuleResources? {
    guard case .int(let index)? = argument else { return nil }
    return tokens.packageResources.resources(at: index)
}

@MainActor
func resourceBundle(_ argument: ViewArgument?, _ tokens: RenderContext) -> Bundle {
    guard let resources = packageModuleResources(argument, tokens) else { return programResourceBundle }
    return packageBundles.bundle(for: resources) ?? programResourceBundle
}

@MainActor
func packageColor(_ name: String, _ bundle: ViewArgument?, _ tokens: RenderContext) -> Color {
    guard let resources = packageModuleResources(bundle, tokens) else { return Color(name, bundle: programResourceBundle) }
    guard let asset = resources.colors[name] else { return Color(name, bundle: resourceBundle(bundle, tokens)) }
    return Color(AssetColorStyle(asset: asset))
}

@MainActor
func packageImage(_ name: String, _ bundle: ViewArgument?, decorative: Bool, variableValue: Double?, _ tokens: RenderContext) -> Image {
    let fallbackBundle = resourceBundle(bundle, tokens)
    guard let resources = packageModuleResources(bundle, tokens), let asset = resources.images[name],
          let variant = asset.variant(forDisplayScale: Double(tokens.displayScale)), let decoded = decodedPackageImages.image(at: variant.file) else {
        return missingImage(name, bundle: fallbackBundle, decorative: decorative, variableValue: variableValue)
    }
    let scale = CGFloat(variant.scale)
    let image = decorative ? Image(decorative: decoded, scale: scale) : Image(decoded, scale: scale, label: Text(LocalizedStringKey(name), bundle: fallbackBundle))
    switch asset.renderingIntent {
    case .template: return image.renderingMode(.template)
    case .original: return image.renderingMode(.original)
    case .default: return image
    }
}

private func missingImage(_ name: String, bundle: Bundle, decorative: Bool, variableValue: Double?) -> Image {
    switch (decorative, variableValue) {
    case (true, let value?): Image(decorative: name, variableValue: value, bundle: bundle)
    case (true, nil): Image(decorative: name, bundle: bundle)
    case (false, let value?): Image(name, variableValue: value, bundle: bundle)
    case (false, nil): Image(name, bundle: bundle)
    }
}

struct AssetColorStyle: ShapeStyle, Hashable {
    let asset: AssetColor

    func resolve(in environment: EnvironmentValues) -> Color.Resolved {
        let components = environment.colorScheme == .dark ? asset.dark ?? asset.any : asset.any
        return Color.Resolved(
            colorSpace: components.space == .displayP3 ? .displayP3 : .sRGB,
            red: Float(components.red),
            green: Float(components.green),
            blue: Float(components.blue),
            opacity: Float(components.alpha)
        )
    }
}

private final class PackageBundles: Sendable {
    private let opened = Mutex<[URL: Bundle]>([:])

    func bundle(for resources: ModuleResources) -> Bundle? {
        opened.withLock { bundles in
            if let bundle = bundles[resources.bundleDirectory] { return bundle }
            guard let bundle = Bundle(url: resources.bundleDirectory) else { return nil }
            bundles[resources.bundleDirectory] = bundle
            return bundle
        }
    }
}

private let maximumPackageImagePixels = 4096 * 4096
private let maximumDecodedPackageImagePixels = 4 * maximumPackageImagePixels

private final class DecodedPackageImages: Sendable {
    private let cache = Mutex(DecodedImageCache())

    func image(at file: URL) -> CGImage? {
        if let cached = cache.withLock({ $0.images[file] }) { return cached }
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int, let height = properties[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0, width * height <= maximumPackageImagePixels,
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return nil }
        cache.withLock { $0.insert(image, at: file, pixels: width * height) }
        return image
    }
}

private let packageBundles = PackageBundles()
private let decodedPackageImages = DecodedPackageImages()

private struct DecodedImageCache {
    var images: [URL: CGImage] = [:]
    var order: [(file: URL, pixels: Int)] = []
    var pixels = 0

    mutating func insert(_ image: CGImage, at file: URL, pixels added: Int) {
        guard images[file] == nil else { return }
        while pixels + added > maximumDecodedPackageImagePixels, !order.isEmpty {
            let oldest = order.removeFirst()
            images[oldest.file] = nil
            pixels -= oldest.pixels
        }
        images[file] = image
        order.append((file, added))
        pixels += added
    }
}
