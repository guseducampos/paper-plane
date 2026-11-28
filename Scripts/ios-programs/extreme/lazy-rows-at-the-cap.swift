import SwiftUI

struct ContentView: View {
    @State private var counter = 0

    var body: some View {
        VStack {
            Button("Counter \(counter)") { counter += 1 }
            ScrollView {
                LazyVStack {
                    ForEach(0..<100_000, id: \.self) { number in
                        Text("Row \(number)")
                    }
                }
            }
        }
    }
}
