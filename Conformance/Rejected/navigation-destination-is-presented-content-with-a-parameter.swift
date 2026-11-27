import SwiftUI

struct ContentView: View {
    @State private var isShowing = false

    var body: some View {
        NavigationStack {
            Button("Show") { isShowing = true }
                .navigationDestination(isPresented: $isShowing) { shown in
                    Text("Detail \(shown)")
                }
        }
    }
}
