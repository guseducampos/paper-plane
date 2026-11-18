import SwiftUI

struct Empty: View {
    var body: some View {
        ContentUnavailableView {
            Text("Inner")
        } description: {
            Text("Nested through a view")
        }
    }
}

struct ContentView: View {
    var body: some View {
        ContentUnavailableView {
            Text("Outer")
        } description: {
            Text("Holds a child view")
        } actions: {
            Empty()
        }
    }
}
