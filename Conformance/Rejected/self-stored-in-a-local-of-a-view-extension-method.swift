import SwiftUI

extension View {
    func boxed() -> some View {
        let me = self
        return me.border(Color.red)
    }
}

struct ContentView: View {
    var body: some View {
        Text("a").boxed()
    }
}
