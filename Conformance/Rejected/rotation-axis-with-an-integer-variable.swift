import SwiftUI

struct ContentView: View {
    @State private var n = 1

    var body: some View {
        Text("a").rotation3DEffect(.degrees(30), axis: (x: n, y: 0, z: 1))
    }
}
