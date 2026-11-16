import SwiftUI

struct ContentView: View {
    @State private var minutes = 5

    var body: some View {
        Picker("Minutes", selection: $minutes) {
            Text("5").tag(5)
            Text("10").tag(10)
        }
        .pickerStyle(.wheel)
    }
}
