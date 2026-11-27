import SwiftUI

final class Model: ObservableObject {
    @Published var value = 0
}

struct ContentView: View {
    @StateObject private var model = Model()
    @State private var seen = 0

    var body: some View {
        Text("\(seen)")
            .onReceive(model.$value) { seen = $0 }
    }
}
