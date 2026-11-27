import SwiftUI

struct ContentView: View {
    @State private var path: [Int] = []
    @State private var isShowing = false

    var body: some View {
        NavigationStack(path: $path) {
            Button("Show") { isShowing = true }
                .navigationDestination(isPresented: $isShowing) {
                    Text("Detail")
                }
        }
    }
}
