import SwiftUI

struct ContentView: View {
    @State private var size = 1
    @State private var flavor = "Mint"
    private let flavors = ["Mint", "Lemon", "Berry"]

    var body: some View {
        NavigationStack {
            Form {
                Picker("Size", selection: $size) {
                    Text("Small").tag(0)
                    Text("Medium").tag(1)
                    Text("Large").tag(2)
                }
                .pickerStyle(.segmented)
                Picker("Flavor", selection: $flavor) {
                    ForEach(flavors, id: \.self) { Text($0) }
                }
                .pickerStyle(.menu)
                Picker("Flavor list", selection: $flavor) {
                    ForEach(flavors, id: \.self) { Text($0) }
                }
                .pickerStyle(.navigationLink)
                Picker("Inline size", selection: $size) {
                    Text("S").tag(0)
                    Text("M").tag(1)
                }
                .pickerStyle(.inline)
            }
            .navigationTitle("Order")
        }
    }
}
