import SwiftUI

struct ContentView: View {
    let name: String? = "a"

    var body: some View {
        VStack {
            if let shown = name {
                Text(shown)
            }
            Text(shown)
        }
    }
}
