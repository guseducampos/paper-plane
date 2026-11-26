import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            var pool = ["x", "y", "z"]
            ForEach(0..<1, id: \.self) { _ in
                Text("left \(pool.count)")
            }
            let taken = pool.removeFirst()
            Text(taken)
        }
        .padding()
    }
}
