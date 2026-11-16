import SwiftUI

struct Problem: LocalizedError {
    var errorDescription: String? { "Problem" }
}

struct ContentView: View {
    @State private var isShowing = false
    @State private var failure: Problem? = nil
    var body: some View {
        Text("Main")
            .alert(isPresented: $isShowing, error: failure) { _ in
                Button("OK") { }
            } message: { _ in
                Text("Details")
            }
    }
}
