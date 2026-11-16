import SwiftUI

struct ContentView: View {
    @State private var choice = 0
    let includes = true
    var body: some View {
        Picker("Choice", selection: $choice) {
            Text("One").tag(0, includeOptional: includes)
        }
    }
}
