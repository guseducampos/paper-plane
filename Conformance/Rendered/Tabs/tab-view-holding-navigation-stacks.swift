import SwiftUI

struct HomeTab: View {
    var body: some View {
        NavigationStack {
            List(1...4, id: \.self) { number in
                NavigationLink("Item \(number)") {
                    Text("Detail \(number)")
                }
            }
            .navigationTitle("Home")
        }
    }
}

struct ContentView: View {
    @State private var selection = 0

    var body: some View {
        TabView(selection: $selection) {
            Tab("Home", systemImage: "house", value: 0) {
                HomeTab()
            }
            Tab("Account", systemImage: "person", value: 1) {
                NavigationStack {
                    Text("Account")
                        .navigationTitle("Account")
                }
            }
            .badge(3)
        }
        .frame(width: 360, height: 260)
    }
}
