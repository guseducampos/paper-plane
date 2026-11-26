import SwiftUI

struct ContentView: View {
    let items = [1, 2, 3, 4]

    var body: some View {
        VStack {
            var limit = 2
            ForEach(items.filter { $0 > limit }, id: \.self) { item in
                Text("\(item)")
            }
            Text(summary)
        }
        .padding()
    }

    var summary: String {
        func header() -> Int { items.count }
        var total = 0
        items.forEach { total += $0 }
        return "\(header()) \(total)"
    }

    var counted: some View {
        func header() -> Int { 1 }
        header()
        return Text("counted")
    }

    func header() -> some View {
        Text("header")
    }
}
