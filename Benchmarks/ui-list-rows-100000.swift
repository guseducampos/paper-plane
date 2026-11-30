import SwiftUI

struct ListRow: View {
    let number: Int

    var body: some View {
        HStack {
            Text("Row \(number)")
            Spacer()
            Text(number.isMultiple(of: 3) ? "third" : "")
        }
    }
}

struct ContentView: View {
    @State private var counter = 0
    @State private var items = Array(0..<99_990)
    @State private var next = -1
    @State private var jumps = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button("Counter \(counter)") { counter += 1 }
                Button("Insert") {
                    items.insert(next, at: 0)
                    next -= 1
                }
                Button("Jump") { jumps += 1 }
            }
            ScrollViewReader { proxy in
                List(items, id: \.self) { number in
                    ListRow(number: number)
                }
                .onChange(of: jumps) {
                    proxy.scrollTo(items[items.count - 1], anchor: .top)
                }
            }
        }
        .frame(width: 400, height: 520)
    }
}
