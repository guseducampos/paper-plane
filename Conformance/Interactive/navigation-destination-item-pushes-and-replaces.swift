import SwiftUI

struct Item: Hashable {
    let number: Int
}

struct ItemScreen: View {
    let item: Item
    @Binding var selected: Item?
    @State private var taps = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 6) {
            Text("Item \(item.number), taps \(taps)")
            Button("Tap") { taps += 1 }
            Button("Next") { selected = Item(number: item.number + 1) }
            Button("Clear") { selected = nil }
            Button("Dismiss") { dismiss() }
        }
        .onAppear { print("appear \(item.number)") }
        .onDisappear { print("disappear \(item.number)") }
        .task { print("task \(item.number)") }
        .onChange(of: item) { print("item changed to \(item.number)") }
    }
}

struct ContentView: View {
    @State private var selected: Item?

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Text("Selected \(selected?.number ?? 0)")
                Button("Open") { selected = Item(number: 1) }
            }
            .navigationDestination(item: $selected) { item in
                ItemScreen(item: item, selected: $selected)
            }
        }
        .onChange(of: selected == nil) { print("selected \(selected?.number ?? 0)") }
        .frame(width: 320, height: 200)
    }
}
