import SwiftUI

struct ContentView: View {
    func label() -> some View {
        Text("a")
    }
    var body: some View {
        Button("Go") {
            let make = label
            _ = make()
        }
    }
}
