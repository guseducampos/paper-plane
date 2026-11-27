import SwiftUI

struct ContentView: View {
    @State private var pushed = false
    @State private var count = 0

    var body: some View {
        NavigationStack {
            VStack {
                Button("Push then pop") {
                    withAnimation(.linear(duration: 0.2)) { pushed = true }
                    count += 1
                    pushed = false
                }
                Text("count \(count)")
            }
            .navigationDestination(isPresented: $pushed) {
                Text("Pushed").onAppear { print("pushed appeared") }
            }
        }
        .onChange(of: pushed) { old, new in print("pushed changed", old, new) }
    }
}
