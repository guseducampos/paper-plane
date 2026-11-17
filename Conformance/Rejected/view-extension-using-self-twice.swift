import SwiftUI

extension View {
    func mirrored() -> some View {
        HStack {
            self
            self.scaleEffect(x: -1, y: 1)
        }
    }
}

struct ContentView: View {
    var body: some View {
        Text("Twin").mirrored()
    }
}
