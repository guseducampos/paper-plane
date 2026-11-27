import SwiftUI

struct ContentView: View {
    @State private var on = false

    var body: some View {
        Button("Go") {
            var transaction = Transaction(animation: .easeIn)
            transaction.disablesAnimations = true
            on.toggle()
        }
    }
}
