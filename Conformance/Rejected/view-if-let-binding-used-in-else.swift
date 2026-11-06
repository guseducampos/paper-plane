import SwiftUI

struct ContentView: View {
    let name: String? = nil

    var body: some View {
        if let shown = name {
            Text(shown)
        } else {
            Text(shown)
        }
    }
}
