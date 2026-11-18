import SwiftUI

struct Outer<Value: Equatable, Content: View>: View {
    let value: Value
    @ViewBuilder let content: () -> Content

    var body: some View {
        Inner(value: value, content: content)
            .padding(4)
            .border(Color.gray)
    }
}

struct Inner<Value: Equatable, Content: View>: View {
    let value: Value
    let content: () -> Content

    var body: some View {
        VStack {
            content()
        }
    }
}

struct Note: View {
    @State private var taps = 0

    var body: some View {
        Button("Note \(taps)") { taps += 1 }
    }
}

struct ContentView: View {
    @State private var total = 0

    var body: some View {
        VStack {
            Button("Reset") { total = 0 }
            Outer(value: total) {
                Text("Total \(total)")
                Button("Add") {
                    total += 1
                    print("total", total)
                }
                Note()
            }
        }
        .frame(width: 220, height: 180)
    }
}
