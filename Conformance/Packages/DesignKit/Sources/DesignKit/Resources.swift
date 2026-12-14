import SwiftUI

public enum DKColors {
    public static let primary = Color("BrandPrimary", bundle: .module)
    public static let vivid = Color("BrandVivid", bundle: .module)
}

public struct DKLogo: View {
    public init() {}

    public var body: some View {
        Image("Badge", bundle: .module)
    }
}

public struct DKGlyph: View {
    public init() {}

    public var body: some View {
        Image(decorative: "Glyph", bundle: .module)
            .foregroundStyle(DKColors.primary)
    }
}

public struct DKWelcome: View {
    let count: Int

    public init(count: Int) {
        self.count = count
    }

    public var body: some View {
        VStack(spacing: DKSpacing.small) {
            Text("dk.greeting", bundle: .module)
            Text("dk.items \(count)", bundle: .module)
            Text("dk.untranslated", bundle: .module)
        }
    }
}
