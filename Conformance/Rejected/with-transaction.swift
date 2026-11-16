import SwiftUI

struct ContentView: View {
    @State private var on = false

    var body: some View {
        Button("Go") {
            withTransaction(Transaction(animation: .default)) {
                on.toggle()
            }
        }
    }
}
