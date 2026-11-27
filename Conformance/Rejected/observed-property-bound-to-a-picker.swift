import SwiftUI

@Observable
final class Model {
    var choice = 1 {
        didSet { print("choice", choice) }
    }
}

struct ContentView: View {
    @State private var model = Model()

    var body: some View {
        @Bindable var model = model
        Picker("Choice", selection: $model.choice) {
            Text("One").tag(1)
            Text("Two").tag(2)
        }
    }
}
