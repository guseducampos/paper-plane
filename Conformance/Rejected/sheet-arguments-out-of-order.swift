import SwiftUI

struct ContentView: View {
    @State private var showing = false
    var body: some View {
        Text("a")
            .sheet(onDismiss: { }, isPresented: $showing) {
                Text("b")
            }
    }
}
