import SwiftUI

struct WidthBadge: ViewModifier {
    func body(content: Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            content
            GeometryReader { proxy in
                Rectangle()
                    .fill(.green)
                    .frame(width: proxy.size.width / 2, height: 6)
            }
            .frame(height: 6)
        }
    }
}

struct MeasuredStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        GeometryReader { proxy in
            configuration.label
                .frame(width: proxy.size.width, height: proxy.size.height)
                .background(.orange.opacity(proxy.size.width > 100 ? 0.6 : 0.3))
        }
        .frame(height: 30)
    }
}

struct Meter: View {
    let fraction: Double

    var body: some View {
        GeometryReader { proxy in
            Capsule()
                .fill(.blue)
                .frame(width: proxy.size.width * fraction, height: 8)
        }
        .frame(height: 8)
    }
}

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Modifier").modifier(WidthBadge())
            Button("Styled") {}
                .buttonStyle(MeasuredStyle())
            Meter(fraction: 0.3)
            Meter(fraction: 0.8)
        }
        .padding()
        .frame(width: 240)
    }
}
