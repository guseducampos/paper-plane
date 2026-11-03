import SwiftUI

struct Counter: View {
    @State private var count = 0

    var body: some View {
        Button("Child \(count)") { count += 1 }
    }
}

struct ContentView: View {
    @State private var show = true

    var body: some View {
        VStack {
            Button("Flip") { show = !show }
            if show {
                Counter()
            }
        }
    }
}
