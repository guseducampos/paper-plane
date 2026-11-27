import SwiftUI

@Observable
final class Model {
    var shows = false
}

struct Holder: View {
    let model: Model

    var body: some View {
        Text("Holder")
            .navigationDestination(isPresented: Binding(get: { model.shows }, set: { model.shows = $0 })) {
                Text("Pushed")
                    .onAppear { print("appear pushed") }
                    .onDisappear { print("disappear pushed") }
            }
    }
}

struct ContentView: View {
    @State private var model = Model()
    @State private var item: Int? = 1

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Button("Show") { model.shows = true }
                Button("Close both") {
                    item = nil
                    model.shows = false
                }
                if item != nil {
                    Holder(model: model)
                }
            }
        }
        .onChange(of: model.shows) { print("shows \(model.shows)") }
        .frame(width: 320, height: 200)
    }
}
