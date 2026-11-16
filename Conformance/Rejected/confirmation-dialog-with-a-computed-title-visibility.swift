import SwiftUI

struct ContentView: View {
    @State private var isShowing = false
    let visibility = Visibility.visible
    var body: some View {
        Button("Options") { isShowing = true }
            .confirmationDialog("Options", isPresented: $isShowing, titleVisibility: visibility) {
                Button("Share") { }
            }
    }
}
