import SwiftUI

struct ContentView: View {
    let name: String? = "a"

    var body: some View {
        if let name {
            Text(name)
        }
    }
}
