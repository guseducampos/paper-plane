import SwiftUI

struct Counter: View {
    let title: String
    @State private var count = 0

    var body: some View {
        Button("\(title) \(count)") {
            count += 1
            print(title, count)
        }
        .onAppear {
            print("appear", title)
        }
    }
}

struct ContentView: View {
    @State private var first = true

    var body: some View {
        VStack {
            Button("Switch") {
                first.toggle()
                print("first", first)
            }
            first ? Counter(title: "A") : Counter(title: "B")
            (first ? Counter(title: "C") : Counter(title: "D")).padding(4)
            chosen
        }
        .padding()
    }

    var chosen: some View {
        if first { Counter(title: "E") } else { Counter(title: "F") }
    }
}
