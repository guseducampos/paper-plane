import SwiftUI

struct ContentView: View {
    @State private var values = [0, 1]
    var body: some View {
        Picker("Choice", sources: $values, selection: \.self) {
            Text("One").tag(0)
        }
    }
}
