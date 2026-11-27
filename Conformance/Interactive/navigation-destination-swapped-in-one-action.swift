import SwiftUI

struct ContentView: View {
    @State private var a = false
    @State private var b = false

    var body: some View {
        NavigationStack {
            Button("Show a") { a = true }
                .navigationDestination(isPresented: $b) {
                    Text("B").onAppear { print("appear b") }
                }
                .navigationDestination(isPresented: $a) {
                    Button("Swap") {
                        a = false
                        b = true
                    }
                    .onAppear { print("appear a") }
                    .onDisappear { print("disappear a") }
                }
        }
        .onChange(of: a) { print("a \(a)") }
        .onChange(of: b) { print("b \(b)") }
        .frame(width: 320, height: 200)
    }
}
