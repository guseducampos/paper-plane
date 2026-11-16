import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("x")
            .rotation3DEffect(.degrees(45), axis: (a: 0, b: 1, c: 0))
    }
}
