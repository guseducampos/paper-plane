import SwiftUI

struct ContentView: View {
    @State private var isShowing = false

    var body: some View {
        NavigationStack {
            List {
                Button("Show") { isShowing = true }
                    .navigationDestination(isPresented: $isShowing) {
                        Text("Detail")
                    }
            }
        }
    }
}
