import SwiftUI

struct ContentView: View {
    @State private var selected: String?
    private let fruits = ["Apple", "Pear"]

    var body: some View {
        NavigationSplitView {
            List(fruits, id: \.self, selection: $selected) { fruit in
                NavigationLink(fruit, value: fruit)
            }
            .navigationTitle("Fruits")
        } detail: {
            if let selected {
                Text("Picked \(selected)")
            } else {
                Text("Pick a fruit")
            }
        }
        .onChange(of: selected) { _, newValue in
            print("selected", newValue ?? "none")
            if newValue == "Pear" {
                selected = nil
            }
        }
    }
}
