import Foundation

public enum AssetColorSpace: String, Sendable, Hashable {
    case sRGB
    case displayP3
}

public struct AssetColorComponents: Sendable, Hashable {
    public let space: AssetColorSpace
    public let red: Double
    public let green: Double
    public let blue: Double
    public let alpha: Double

    public init(space: AssetColorSpace, red: Double, green: Double, blue: Double, alpha: Double) {
        self.space = space
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }
}

public struct AssetColor: Sendable, Hashable {
    public let any: AssetColorComponents
    public let dark: AssetColorComponents?

    public init(any: AssetColorComponents, dark: AssetColorComponents?) {
        self.any = any
        self.dark = dark
    }
}

public struct AssetImageVariant: Sendable, Hashable {
    public let scale: Int
    public let file: URL

    public init(scale: Int, file: URL) {
        self.scale = scale
        self.file = file
    }
}

public enum AssetRenderingIntent: String, Sendable, Hashable {
    case `default`
    case template
    case original
}

public struct AssetImage: Sendable, Hashable {
    public let variants: [AssetImageVariant]
    public let renderingIntent: AssetRenderingIntent

    public init(variants: [AssetImageVariant], renderingIntent: AssetRenderingIntent) {
        self.variants = variants.sorted { $0.scale < $1.scale }
        self.renderingIntent = renderingIntent
    }

    public var isTemplate: Bool {
        renderingIntent == .template
    }

    public func variant(forDisplayScale displayScale: Double) -> AssetImageVariant? {
        variants.first { Double($0.scale) >= displayScale } ?? variants.last
    }
}

public struct ModuleResources: Sendable, Hashable {
    public let module: String
    public let bundleDirectory: URL
    public let colors: [String: AssetColor]
    public let images: [String: AssetImage]

    public init(module: String, bundleDirectory: URL, colors: [String: AssetColor], images: [String: AssetImage]) {
        self.module = module
        self.bundleDirectory = bundleDirectory
        self.colors = colors
        self.images = images
    }
}

public struct PackageResourceSet: Sendable, Hashable {
    public let modules: [ModuleResources]

    public init(_ modules: [ModuleResources]) {
        self.modules = modules
    }

    public static let none = PackageResourceSet([])

    public var moduleNames: [String] {
        modules.map(\.module)
    }

    public func resources(at index: Int) -> ModuleResources? {
        modules.indices.contains(index) ? modules[index] : nil
    }
}
