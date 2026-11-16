import SwiftUI

struct ContentView: View {
    @State private var isShowing = false

    var body: some View {
        Button("Options") { isShowing = true }
            .confirmationDialog("Options", isPresented: $isShowing) {
                Button("Share") { }
            }
    }
}
