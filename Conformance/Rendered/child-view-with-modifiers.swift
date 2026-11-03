import SwiftUI

struct Badge: View {
    var body: some View {
        Text("Badge")
    }
}

struct ContentView: View {
    var body: some View {
        Badge().padding(8).background(Color.green)
    }
}
