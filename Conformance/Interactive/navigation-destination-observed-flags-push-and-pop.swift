import SwiftUI

@Observable
final class Model {
    var showing = false {
        didSet { print("showing set to \(showing)") }
    }
    var selected: Int? {
        didSet { print("selected set to \(selected.map(String.init) ?? "nil")") }
    }
}

struct Shown: View {
    let model: Model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 6) {
            Text("Shown")
            Button("Close") { model.showing = false }
            Button("Dismiss") { dismiss() }
        }
    }
}

struct Picked: View {
    let number: Int
    let model: Model
    @Environment(\.dismiss) private var dismiss
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 6) {
            Text("Picked \(number), taps \(taps)")
            Button("Tap") { taps += 1 }
            Button("Next") { model.selected = number + 1 }
            Button("Clear") { model.selected = nil }
            Button("Dismiss") { dismiss() }
        }
    }
}

struct ContentView: View {
    @State private var model = Model()

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Button("Show") { model.showing = true }
                Button("Open") { model.selected = 1 }
            }
            .navigationDestination(isPresented: $model.showing) { Shown(model: model) }
            .navigationDestination(item: $model.selected) { number in Picked(number: number, model: model) }
        }
        .frame(width: 320, height: 200)
    }
}
