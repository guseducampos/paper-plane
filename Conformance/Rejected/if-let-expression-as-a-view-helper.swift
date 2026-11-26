import SwiftUI

struct ContentView: View {
    let name: String? = "a"

    var label: some View {
        if let name { Text(name) } else { Text("none") }
    }

    var body: some View {
        label
    }
}
