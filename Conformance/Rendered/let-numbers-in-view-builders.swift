import SwiftUI

struct ContentView: View {
    let items = ["a", "b"]

    var body: some View {
        let gap = 8.0
        let fade = 0.5
        let size = 5
        VStack(spacing: gap) {
            Text("Size \(size)").opacity(fade)
            Text("Half \(size / 2)")
            ForEach(items, id: \.self) { item in
                HStack {
                    let upper = item.uppercased()
                    Text(upper)
                }
            }
        }
        .padding()
    }
}
