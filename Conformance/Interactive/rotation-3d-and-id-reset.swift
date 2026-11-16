import SwiftUI

struct Counter: View {
    @State private var taps = 0
    let title: String

    var body: some View {
        Button("\(title) \(taps)") {
            taps += 1
            print(title, "tapped", taps)
        }
    }
}

struct ContentView: View {
    @State private var flipped = false
    @State private var card = 0
    @State private var name = "a"

    var body: some View {
        VStack(spacing: 10) {
            Text(flipped ? "Back" : "Front")
                .padding()
                .background(Color.yellow)
                .rotation3DEffect(.degrees(flipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
            Text("Tilted")
                .rotation3DEffect(.degrees(30), axis: (1, 0, 0), anchor: .top, perspective: 0.5)
            Counter(title: "Card \(card)").id(card)
            Counter(title: "Named \(name)").id(name)
            Button("Flip") { withAnimation(.easeInOut(duration: 0.4)) { flipped.toggle() } }
            Button("Next") { card += 1 }
            Button("Rename") { name = name == "a" ? "b" : "a" }
        }
        .padding()
    }
}
