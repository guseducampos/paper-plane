import SwiftUI

struct Row<Label: View>: View {
    let label: Label

    var body: some View {
        HStack {
            label
            Spacer()
        }
    }
}

struct Pair<Data> {
    let first: Data
    let second: Data
}

struct ContentView: View {
    let pair = Pair<Int>(first: 1, second: 2)

    var body: some View {
        Row(label: Text("\(pair.first + pair.second)"))
            .padding()
            .frame(width: 200)
    }
}
