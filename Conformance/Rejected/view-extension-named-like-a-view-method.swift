import SwiftUI

extension View {
    func padding() -> some View {
        border(Color.red)
    }
}

struct ContentView: View {
    var body: some View {
        Text("Hello").padding()
    }
}
