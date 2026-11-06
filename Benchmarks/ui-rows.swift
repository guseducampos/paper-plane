import SwiftUI

struct Row: View {
    let number: Int
    @State private var isOn = false

    var body: some View {
        HStack {
            Text("Row \(number)")
                .font(.headline)
            Spacer()
            Toggle("Done", isOn: $isOn)
            if isOn {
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
    @State private var count = 200
    @State private var note = ""

    var body: some View {
        VStack(alignment: .leading) {
            Button("Add row") { count += 1 }
            TextField("Note", text: $note)
            Text("Note: \(note)")
            ForEach(0..<count, id: \.self) { number in
                Row(number: number)
            }
        }
        .padding()
        .frame(width: 360)
    }
}
