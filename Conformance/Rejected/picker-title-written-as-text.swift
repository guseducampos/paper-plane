import SwiftUI

struct ContentView: View {
    @State private var choice = 0
    var body: some View {
        Picker(Text("Choice"), selection: $choice) {
            Text("One").tag(0)
        }
    }
}
