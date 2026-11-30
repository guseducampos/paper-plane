import SwiftUI

struct Fruit: Hashable {
    let name: String
}

@Observable
final class Model {
    var selected: Fruit? {
        didSet { print("selected \(selected?.name ?? "nil")") }
    }
}

struct Detail: View {
    let fruit: Fruit
    let model: Model
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 6) {
            Text("\(fruit.name), taps \(taps)")
            Button("Tap") { taps += 1 }
            Button("Same") { model.selected = Fruit(name: fruit.name) }
            Button("Other") { model.selected = Fruit(name: fruit.name == "Apple" ? "Pear" : "Apple") }
        }
        .onAppear { print("appear \(fruit.name)") }
        .onDisappear { print("disappear \(fruit.name)") }
    }
}

struct ContentView: View {
    @State private var model = Model()

    var body: some View {
        NavigationStack {
            Button("Open") { model.selected = Fruit(name: "Apple") }
                .navigationDestination(item: $model.selected) { fruit in
                    Detail(fruit: fruit, model: model)
                }
        }
        .frame(width: 320, height: 200)
    }
}
