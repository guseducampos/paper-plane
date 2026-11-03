import SwiftUI

struct Counter: View {
    let name: String
    @State private var count = 0

    var body: some View {
        VStack {
            Text(name)
            Text("\(count)")
            Button("Add") { count += 1 }
        }
    }
}

struct ContentView: View {
    var body: some View {
        HStack {
            Counter(name: "a")
            Counter(name: "b")
        }
    }
}
