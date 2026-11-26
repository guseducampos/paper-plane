import SwiftUI

struct Pair: View {
    let first: String
    let second: String

    var body: some View {
        Text(first)
        let joined = first + second
        Text(joined)
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 4) {
            Pair(first: "a", second: "b")
            HStack {
                Pair(first: "c", second: "d")
            }
            Pair(first: "e", second: "f")
                .padding(4)
                .border(Color.red)
            summary
            footer(2)
        }
        .padding()
    }

    @ViewBuilder
    var summary: some View {
        Text("Summary")
        Divider()
        Text("End")
    }

    @ViewBuilder
    func footer(_ count: Int) -> some View {
        let label = "Footer"
        Text(label)
        Text("\(count)")
            .foregroundStyle(.secondary)
    }
}
