import SwiftUI

struct Profile: View {
    let name: String
    let count: Int

    var body: some View {
        VStack(alignment: .leading) {
            Text("Name: \(name)")
            Text("Items: \(count)")
                .navigationTitle(Text("Inner \(count)").bold())
        }
        .navigationTitle("Profile of **\(name)**")
        .navigationSubtitle(name + " details")
    }
}

struct ContentView: View {
    let title = "Library"

    var body: some View {
        NavigationStack {
            VStack {
                Profile(name: "Ada", count: 3)
                Divider()
                Text(title)
                    .navigationTitle(title)
            }
            .padding(24)
        }
    }
}
