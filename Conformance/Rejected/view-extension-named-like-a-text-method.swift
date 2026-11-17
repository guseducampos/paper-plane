import SwiftUI

extension View {
    func bold() -> some View {
        border(Color.red)
    }
}

struct ContentView: View {
    var body: some View {
        Text("Hello").bold().padding()
    }
}
