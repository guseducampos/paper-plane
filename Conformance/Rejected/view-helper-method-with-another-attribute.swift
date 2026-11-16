import SwiftUI

struct ContentView: View {
    @inline(__always)
    func row() -> some View {
        Text("a")
    }

    var body: some View {
        row()
    }
}
