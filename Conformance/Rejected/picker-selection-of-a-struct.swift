import SwiftUI

struct Choice: Hashable {
    let number: Int
}

struct ContentView: View {
    @State private var choice = Choice(number: 1)
    var body: some View {
        Picker("Choice", selection: $choice) {
            Text("One").tag(Choice(number: 1))
        }
    }
}
