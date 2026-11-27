import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Button("Count \(count)") {
            for _ in 0..<10_000 {
                withAnimation {}
            }
            withAnimation(.easeInOut) { count += 1 }
        }
    }
}
