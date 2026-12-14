import SwiftUI

public struct DKBadge: View {
    let text: String
    let tone: DKTone

    public init(_ text: String, tone: DKTone = .calm) {
        self.text = text
        self.tone = tone
    }

    public var body: some View {
        Text(text)
            .font(.caption)
            .padding(DKSpacing.small)
            .background(tone == .calm ? Color.green.opacity(0.2) : Color.dkAccent.opacity(0.2), in: Capsule())
    }
}

public struct DKCard<Content: View>: View {
    let title: String
    let content: () -> Content

    public init(title: String, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.content = content
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: DKSpacing.small) {
            Text(title).font(.headline)
            content()
        }
        .padding(DKSpacing.medium)
        .background(Color.gray.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
    }
}

public struct DKCounter: View {
    @State private var count = 0

    public init() {}

    public var body: some View {
        Button("Count \(count)") {
            count += 1
            print("count", count)
        }
    }
}

struct DKInternalRow: View {
    var body: some View {
        Text("internal")
    }
}

extension View {
    public func dkCardStyle() -> some View {
        padding(DKSpacing.medium).background(Color.dkAccent.opacity(0.1))
    }

    func dkInternalStyle() -> some View {
        padding(1)
    }
}

public struct DKToggleRow: View {
    let title: String
    @Binding var isOn: Bool

    public init(_ title: String, isOn: Binding<Bool>) {
        self.title = title
        self._isOn = isOn
    }

    public var body: some View {
        Toggle(title, isOn: $isOn)
            .padding(DKSpacing.small)
    }
}
