import SwiftUI

@Observable
final class Model {
    var writes = 0
    var a = false {
        didSet { writes += 1 }
    }
    var b = false {
        didSet { writes += 1 }
    }
}

struct ContentView: View {
    @State private var model = Model()

    var body: some View {
        VStack(spacing: 6) {
            Text("writes \(model.writes)")
            NavigationStack {
                Button("Show a") { model.a = true }
                    .navigationDestination(isPresented: $model.b) {
                        Text("B")
                    }
                    .navigationDestination(isPresented: $model.a) {
                        Button("Swap") {
                            model.a = false
                            model.b = true
                        }
                    }
            }
        }
        .onChange(of: model.writes) { print("writes \(model.writes)") }
        .frame(width: 320, height: 200)
    }
}
