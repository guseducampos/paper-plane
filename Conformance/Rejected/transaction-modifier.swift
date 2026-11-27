import SwiftUI

struct ContentView: View {
    @State private var on = false

    var body: some View {
        Button("Go") { withAnimation { on.toggle() } }
            .opacity(on ? 1 : 0.5)
            .transaction { transaction in
                transaction.animation = nil
            }
    }
}
