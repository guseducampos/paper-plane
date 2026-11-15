import SwiftUI

struct Screens {
    struct Home: View {
        var body: some View {
            Text("Home")
        }
    }
}

struct ContentView: View {
    var body: some View {
        Screens.Home()
    }
}
