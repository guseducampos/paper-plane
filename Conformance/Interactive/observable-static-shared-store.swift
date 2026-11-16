import SwiftUI

@MainActor @Observable final class Store {
    static let shared = Store()
    var total = 0
}

struct ContentView: View {
    var body: some View {
        VStack {
            Text("Total \(Store.shared.total)")
            Button("Bump") {
                Store.shared.total += 1
                print("total", Store.shared.total)
            }
        }
    }
}
