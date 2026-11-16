import SwiftUI

struct ContentView: View {
    @State private var on = false

    var body: some View {
        Button("Go") {
            withAnimation(.easeIn) {
                on.toggle()
            } completion: {
                print("done")
            }
        }
    }
}
