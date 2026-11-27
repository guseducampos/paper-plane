import SwiftUI

@Observable
final class Model {
    var query = "" {
        didSet { print(query) }
    }
}

struct Field: View {
    @Binding var text: String

    var body: some View {
        TextField("Search", text: $text)
    }
}

struct ContentView: View {
    @State private var model = Model()

    var body: some View {
        @Bindable var model = model
        Field(text: $model.query)
    }
}
