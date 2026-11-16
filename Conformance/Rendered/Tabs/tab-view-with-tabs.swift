import SwiftUI

struct ContentView: View {
    let name = "Library"

    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                VStack {
                    Text("Home screen")
                    Text("Second line")
                }
            }
            Tab(name, systemImage: "books.vertical") {
                Text("The library")
            }
            .badge(4)
            Tab("Settings", systemImage: "gear") {
                Text("Settings")
            }
        }
        .frame(width: 360, height: 220)
    }
}
