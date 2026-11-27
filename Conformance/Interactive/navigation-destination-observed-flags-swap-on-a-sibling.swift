import SwiftUI

@Observable
final class Model {
    var a = false {
        didSet { print("a set to \(a)") }
    }
    var b = false {
        didSet { print("b set to \(b)") }
    }
}

struct ContentView: View {
    @State private var model = Model()

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Button("Show a") { model.a = true }
                    .navigationDestination(isPresented: $model.a) {
                        Button("Swap") {
                            model.a = false
                            model.b = true
                        }
                        .onAppear { print("appear a") }
                        .onDisappear { print("disappear a") }
                    }
                Text("Sibling")
                    .navigationDestination(isPresented: $model.b) {
                        Text("B").onAppear { print("appear b") }
                    }
            }
        }
        .frame(width: 320, height: 200)
    }
}
