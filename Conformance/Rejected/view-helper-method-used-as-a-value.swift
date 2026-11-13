import SwiftUI

struct ContentView: View {
    let flag = true
    func label() -> some View {
        Text("a")
    }
    var body: some View {
        Button("Go") { _ = label() }
    }
}
