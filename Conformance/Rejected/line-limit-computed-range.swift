import SwiftUI

struct ContentView: View {
    let most = 4

    var body: some View {
        Text("a").lineLimit(1...most)
    }
}
