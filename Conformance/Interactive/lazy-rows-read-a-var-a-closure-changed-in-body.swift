import SwiftUI

struct ContentView: View {
    @State private var base = 3

    var body: some View {
        var offset = 0
        [base, 4, 5].forEach { offset += $0 }
        return VStack(spacing: 0) {
            Button("Base \(base)") { base += 10 }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<3000, id: \.self) { number in
                        Text("Row \(number) offset \(offset)")
                            .frame(height: 30)
                    }
                }
            }
            .frame(height: 200)
        }
        .frame(width: 300)
    }
}
