import SwiftUI

struct ContentView: View {
    var body: some View {
        Color.blue.frame(width: 100, height: 50).chartBackground { _ in Text("under") }
    }
}
