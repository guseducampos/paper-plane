import SwiftUI

struct ContentView: View {
    let names = ["Ann", "Bea"]

    var body: some View {
        NavigationSplitView {
            List {
                ForEach(names, id: \.self) { name in
                    HStack {
                        Image(systemName: "person")
                        NavigationLink(name) { Text("Detail \(name)") }
                    }
                }
            }
        } detail: {
            Text("Select a person")
        }
    }
}
