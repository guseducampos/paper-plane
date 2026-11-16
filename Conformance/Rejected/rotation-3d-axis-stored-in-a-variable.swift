import SwiftUI

struct ContentView: View {
    let axis = (x: 0.0, y: 1.0, z: 0.0)

    var body: some View {
        Text("x")
            .rotation3DEffect(.degrees(45), axis: axis)
    }
}
