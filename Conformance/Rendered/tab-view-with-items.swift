import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Text("Home screen")
                .tabItem {
                    Label("Home", systemImage: "house")
                }
            Text("Settings screen")
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
        .frame(width: 360, height: 240)
    }
}
