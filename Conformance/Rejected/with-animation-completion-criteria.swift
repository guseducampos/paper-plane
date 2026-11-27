import SwiftUI

struct ContentView: View {
    @State private var on = false

    var body: some View {
        Button("Go") {
            withAnimation(.easeIn, completionCriteria: .removed) {
                on.toggle()
            } completion: {
                print("done")
            }
        }
    }
}
