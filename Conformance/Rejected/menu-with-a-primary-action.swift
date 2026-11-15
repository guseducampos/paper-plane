import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Menu("Options \(count)") {
            Button("Reset") { count = 0 }
        } primaryAction: {
            count += 1
        }
    }
}
