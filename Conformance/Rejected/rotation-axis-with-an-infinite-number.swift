import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("a").rotation3DEffect(.degrees(30), axis: (x: .infinity, y: 0, z: 0))
    }
}
