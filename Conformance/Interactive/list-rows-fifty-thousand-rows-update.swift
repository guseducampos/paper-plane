import SwiftUI

struct Row: View {
    let number: Int

    var body: some View {
        HStack {
            Text("Row \(number)")
            Spacer()
            Text(number.isMultiple(of: 7) ? "seventh" : "")
        }
    }
}

struct ContentView: View {
    @State private var counter = 0
    @State private var count = 50_000

    var body: some View {
        VStack(spacing: 0) {
            Button("Counter \(counter)") { counter += 1 }
            Button("Add a row") { count += 1 }
            Text("\(count) rows, counter \(counter)")
            List(0..<count, id: \.self) { number in
                Row(number: number)
            }
            .frame(height: 240)
        }
        .frame(width: 320)
    }
}
