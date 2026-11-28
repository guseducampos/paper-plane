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
    @State private var counter = 0
    @State private var count = 100000

    var body: some View {
        VStack(spacing: 0) {
            Button("Counter \(counter)") { counter += 1 }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<count, id: \.self) { number in
                        Row(number: number)
                    }
                }
            }
        }
        .frame(width: 400, height: 520)
    }
}
