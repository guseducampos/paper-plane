import SwiftUI

struct ContentView: View {
    @State private var choice = 0
    var body: some View {
        Picker("Choice", selection: $choice) {
            Text("One").tag(0)
        } currentValueLabel: {
            Text("Current")
        }
    }
}
