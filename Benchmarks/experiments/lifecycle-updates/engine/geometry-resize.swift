import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Grow") { count += 17 }
            GeometryReader { proxy in
                Text("height \(proxy.size.height)")
                    .onChange(of: proxy.size.height) { old, new in print("reader onChange \(old)->\(new)") }
            }
            .frame(height: CGFloat(20 + count))
        }
        .frame(width: 400, height: 520, alignment: .top)
    }
}
