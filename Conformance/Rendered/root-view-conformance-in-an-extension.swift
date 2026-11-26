import SwiftUI

struct ContentView {
    let title = "Root"
}

extension ContentView: View {
    var body: some View {
        Text(title)
        Text("from an extension")
    }
}
