import SwiftUI

@Observable
final class Model {
    var count = 0
}

struct Counter {
    var count = 0

    mutating func bump(_ during: () -> Void) {
        during()
        count += 1
    }
}

struct Child: View {
    @Binding var value: Int
    let during: () -> Void

    var body: some View {
        Button("Binding") { update(&value, during) }
    }
}

func update(_ value: inout Int, _ during: () -> Void) {
    during()
    value += 1
}

struct ContentView: View {
    @State private var count = 0
    @State private var bound = 0
    @State private var counter = Counter()
    @State private var optional: Counter? = Counter()
    @State private var model = Model()
    @State private var other = 0

    var body: some View {
        VStack {
            Text("count \(count) bound \(bound) counter \(counter.count) optional \(optional?.count ?? -1) model \(model.count) other \(other)")
                .onChange(of: count) { old, new in print("count changed", old, new) }
                .onChange(of: bound) { old, new in print("bound changed", old, new) }
                .onChange(of: counter.count) { old, new in print("counter changed", old, new) }
                .onChange(of: optional?.count) { old, new in print("optional changed", old ?? -1, new ?? -1) }
                .onChange(of: model.count) { old, new in print("model changed", old, new) }
                .onChange(of: other) { old, new in print("other changed", old, new) }
            Button("Inout") { update(&count, animateOther) }
            Child(value: $bound, during: animateOther)
            Button("Mutating") { counter.bump(animateOther) }
            Button("Optional chain") { optional?.bump(animateOther) }
            Button("Observable") { update(&model.count, animateOther) }
        }
        .padding()
    }

    func animateOther() {
        withAnimation(.linear(duration: 0.2)) { other += 1 }
    }
}
