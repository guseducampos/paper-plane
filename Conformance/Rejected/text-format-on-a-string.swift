import SwiftUI

struct ContentView: View {
    var body: some View {
        Text(["a", "b"], format: .list(type: .and))
    }
}
