import SwiftUI

struct ContentView: View {
    @MainActor
    func row() -> some View {
        Text("a")
    }

    var body: some View {
        row()
    }
}
