import SwiftUI

struct ContentView: View {
    let flag: Bool? = true

    var body: some View {
        Text(flag.map { _ in "**bold**" } ?? "x")
            .padding()
    }
}
