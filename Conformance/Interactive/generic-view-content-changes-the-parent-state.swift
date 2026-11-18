import SwiftUI

struct Outer<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        Inner(content: content)
            .padding(4)
            .border(Color.gray)
    }
}

struct Inner<Content: View>: View {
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
            Outer {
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
