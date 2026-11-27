import SwiftUI

struct ContentView: View {
    let flags = [true]

    var body: some View {
        Text(flags.map { _ in "**bold**" }.first ?? "x")
            .padding()
    }
}
