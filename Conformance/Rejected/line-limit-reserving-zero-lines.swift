import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("a").lineLimit(0, reservesSpace: true)
    }
}
