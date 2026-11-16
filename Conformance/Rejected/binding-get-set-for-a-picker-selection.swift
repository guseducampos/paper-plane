import SwiftUI

struct ContentView: View {
    @State private var size = 1

    var body: some View {
        Picker("Size", selection: Binding(get: { size }, set: { size = $0 })) {
            Text("S").tag(0)
            Text("M").tag(1)
        }
    }
}
