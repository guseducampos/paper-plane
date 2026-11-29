import SwiftUI

struct TallRow: View {
    let number: Int

    var body: some View {
        Text("Row \(number)")
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 24 + CGFloat(number % 4) * 16)
            .background(number % 2 == 0 ? Color.gray.opacity(0.2) : Color.clear)
    }
}

struct ContentView: View {
    @State private var target = 0
    @State private var jumps = 0

    var body: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0) {
                Text("Jumps \(jumps) to \(target)")
                    .font(.caption)
                HStack {
                    Button("Far") {
                        target = 2500
                        jumps += 1
                    }
                    Button("Last") {
                        target = 3999
                        jumps += 1
                    }
                    Button("Top") {
                        target = 0
                        jumps += 1
                    }
                }
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(0..<4000, id: \.self) { number in
                            TallRow(number: number)
                        }
                    }
                }
                .frame(height: 220)
            }
            .onChange(of: jumps) {
                proxy.scrollTo(target, anchor: .top)
            }
        }
        .frame(width: 300)
    }
}
