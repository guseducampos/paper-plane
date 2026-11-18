import SwiftUI

struct ContentView: View {
    var body: some View {
        wrapped { Text("a") }
    }

    func wrapped<Value: Hashable, Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
    }
}
