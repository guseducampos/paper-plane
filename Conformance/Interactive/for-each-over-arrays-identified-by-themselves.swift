import SwiftUI

struct Row: View {
    let keys: [String]
    @State private var taps = 0

    var body: some View {
        HStack {
            Text(keys.joined(separator: " "))
            Button("Tap \(keys.first ?? "")") {
                taps += 1
                print("tapped", keys, taps)
            }
            Text("\(taps)")
        }
    }
}

struct ContentView: View {
    @State private var rows = [["7", "8"], ["4", "5"], ["1", "2"]]
    private let numbers = [[1, 2], [3], []]

    var body: some View {
        VStack(spacing: 8) {
            Button("Drop last") {
                rows.removeLast()
                print("dropped", rows.count)
            }
            ForEach(rows, id: \.self) { keys in
                Row(keys: keys)
            }
            HStack {
                ForEach(numbers, id: \.self) { group in
                    Text("\(group.count)")
                }
            }
        }
        .padding()
        .frame(width: 320, height: 240)
    }
}
