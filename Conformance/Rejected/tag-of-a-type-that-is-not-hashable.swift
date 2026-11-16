import SwiftUI

struct Plain {
    let number: Int
}

struct ContentView: View {
    @State private var choice = 0
    var body: some View {
        Picker("Choice", selection: $choice) {
            Text("One").tag(Plain(number: 0))
        }
    }
}
