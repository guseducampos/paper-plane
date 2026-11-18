import SwiftUI

struct Counter: View {
    @State private var count = 0

    var body: some View {
        Button("Count \(count)") {
            count += 1
        }
    }
}

struct ContentView: View {
    @State private var wide = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(wide ? "Narrow" : "Widen") {
                wide.toggle()
            }
            GeometryReader { proxy in
                VStack(alignment: .leading) {
                    Text("width \(Int(proxy.size.width))")
                    Counter()
                    Rectangle()
                        .fill(.blue)
                        .frame(width: proxy.size.width / 3, height: 8)
                }
            }
            .frame(width: wide ? 240 : 140, height: 70)
        }
        .padding()
        .frame(width: 280, alignment: .leading)
    }
}
