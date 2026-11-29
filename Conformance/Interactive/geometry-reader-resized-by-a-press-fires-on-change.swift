import SwiftUI

struct ContentView: View {
    @State private var grown = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Grow \(grown)") { grown += 17 }
            GeometryReader { proxy in
                Text("height \(proxy.size.height)")
                    .onChange(of: proxy.size.height) { old, new in print("reader height", old, new) }
                    .onChange(of: proxy.size.width) { old, new in print("reader width", old, new) }
            }
            .frame(width: 200 + CGFloat(grown), height: 20 + CGFloat(grown))
        }
        .frame(width: 300, height: 120, alignment: .top)
    }
}
