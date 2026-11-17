import SwiftUI

struct ContentView: View {
    let site = URL(string: "https://example.com/docs")!
    let title = "Read the docs"

    var body: some View {
        VStack(spacing: 12) {
            Link("Open the site", destination: site)
            Link(title, destination: site)
            Link(destination: site) {
                Label("Open in browser", systemImage: "safari")
            }
            Link(destination: URL(string: "https://example.com/about")!) {
                Text("About").bold()
            }
            .tint(.purple)
        }
        .padding()
    }
}
