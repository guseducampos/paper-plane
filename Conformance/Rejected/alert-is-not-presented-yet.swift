import SwiftUI

struct ContentView: View {
    @State private var isShowing = false

    var body: some View {
        Button("Delete") { isShowing = true }
            .alert("Delete everything?", isPresented: $isShowing) {
                Button("Delete", role: .destructive) { }
            }
    }
}
