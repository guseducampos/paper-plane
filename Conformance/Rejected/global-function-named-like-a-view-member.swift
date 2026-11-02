import SwiftUI

func tag(_ name: String) -> String {
    name
}

struct ContentView: View {
    var body: some View {
        Text(tag("label"))
    }
}
