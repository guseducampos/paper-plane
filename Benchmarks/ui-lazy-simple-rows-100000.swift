import SwiftUI

struct SimpleRow: View {
    let number: Int

    var body: some View {
        Text("Row \(number)")
            .frame(height: 30)
    }
}

struct ContentView: View {
    @State private var counter = 0
    @State private var count = 100000

    var body: some View {
        VStack(spacing: 0) {
            Button("Counter \(counter)") { counter += 1 }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<count, id: \.self) { number in
                        SimpleRow(number: number)
                    }
                }
            }
        }
        .frame(width: 400, height: 520)
    }
}
