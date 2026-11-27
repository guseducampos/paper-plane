import SwiftUI

@Observable
final class Model {
    var selected: Int? {
        didSet { print("didSet \(selected.map(String.init) ?? "nil")") }
    }
}

struct Detail: View {
    let model: Model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button("Done") {
            model.selected = nil
            dismiss()
        }
    }
}

struct ContentView: View {
    @State private var model = Model()

    var body: some View {
        NavigationStack {
            Button("Open") { model.selected = 1 }
                .navigationDestination(item: $model.selected) { _ in Detail(model: model) }
        }
        .frame(width: 320, height: 200)
    }
}
