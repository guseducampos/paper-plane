import SwiftUI

struct ContentView: View {
    struct UUID {
        let value = 3
    }

    let id = UUID()

    var body: some View {
        Text(id.uuidString)
    }
}
