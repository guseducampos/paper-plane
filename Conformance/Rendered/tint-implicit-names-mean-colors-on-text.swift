import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Text("a").foregroundStyle(.tint).tint(.primary)
            Text("b").foregroundStyle(.tint).tint(.secondary)
        }
        .foregroundStyle(.red)
    }
}
