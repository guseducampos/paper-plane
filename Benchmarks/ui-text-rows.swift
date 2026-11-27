import SwiftUI

struct Row: View {
    let number: Int
    let done: Bool

    var body: some View {
        HStack {
            Text("Row \(number)")
                .font(.headline)
            Spacer()
            Text(done ? "on" : "off")
            if done {
                Text("Done")
                    .foregroundStyle(.green)
            } else {
                Text("Open")
                    .foregroundStyle(.blue)
            }
        }
        .padding(4)
    }
}

struct ContentView: View {
    @State private var count = 1000
    @State private var doneRow = -1

    var body: some View {
        VStack(alignment: .leading) {
            Button("Toggle a row") { doneRow = doneRow == 500 ? -1 : 500 }
            Text("Note")
            ForEach(0..<count, id: \.self) { number in
                Row(number: number, done: number == doneRow)
            }
        }
        .padding()
        .frame(width: 360)
    }
}
