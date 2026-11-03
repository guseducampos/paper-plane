import SwiftUI

struct Counter: View {
    @State private var count = 0

    var body: some View {
        Button("Child \(count)") { count += 1 }
    }
}

struct ContentView: View {
    @State private var outer = 0

    var body: some View {
        VStack {
            Button("Parent \(outer)") { outer += 1 }
            Counter()
        }
    }
}
