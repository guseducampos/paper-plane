import SwiftUI

struct Item: Identifiable {
    let id: Int
    var done = false
}

@Observable
final class Model {
    var items = [Item(id: 1), Item(id: 2)] {
        didSet { print(items.count) }
    }
}

struct ContentView: View {
    @State private var model = Model()

    var body: some View {
        @Bindable var model = model
        ForEach($model.items) { $item in
            Toggle("\(item.id)", isOn: $item.done)
        }
    }
}
