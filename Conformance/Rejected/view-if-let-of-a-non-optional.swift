import SwiftUI

struct ContentView: View {
    let name = "a"

    var body: some View {
        if let shown = name {
            Text(shown)
        }
    }
}
