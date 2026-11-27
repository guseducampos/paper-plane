import SwiftUI

struct Item: Hashable {
    let number: Int
}

@Observable
final class Model {
    var selected: Item? {
        didSet { print("didSet \(selected?.number ?? 0)") }
    }
    var isEditing = false
}

struct Detail: View {
    let item: Item
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 6) {
            Text("Item \(item.number)")
            Button("Dismiss") { dismiss() }
        }
    }
}

struct Editor: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 6) {
            Text("Editing")
            Button("Done") { dismiss() }
        }
    }
}

struct ContentView: View {
    @State private var model = Model()

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Text("Selected \(model.selected?.number ?? 0), editing \(model.isEditing)")
                Button("Open") { model.selected = Item(number: 3) }
                Button("Edit") { model.isEditing = true }
            }
            .navigationDestination(item: $model.selected) { item in
                Detail(item: item)
            }
            .navigationDestination(isPresented: Binding(get: { model.isEditing }, set: { value in
                print("set editing \(value)")
                model.isEditing = value
            })) {
                Editor()
            }
        }
        .frame(width: 320, height: 200)
    }
}
