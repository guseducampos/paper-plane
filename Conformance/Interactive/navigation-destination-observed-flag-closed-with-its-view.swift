import SwiftUI

@Observable
final class Model {
    var shows = false {
        didSet { print("shows set to \(shows)") }
    }
}

struct Holder: View {
    @Bindable var model: Model

    var body: some View {
        Text("Holder")
            .navigationDestination(isPresented: $model.shows) {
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
        .frame(width: 320, height: 200)
    }
}
