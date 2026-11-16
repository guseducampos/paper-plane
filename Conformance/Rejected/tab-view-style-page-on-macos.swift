import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Text("One")
            Text("Two")
        }
        .tabViewStyle(.page)
    }
}
