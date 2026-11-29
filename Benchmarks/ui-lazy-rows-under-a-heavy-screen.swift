import SwiftUI

struct HeavyRow: View {
    let number: Int
    @State private var isOn = false

    var body: some View {
        HStack {
            Text("Setting \(number)")
                .font(.headline)
            Spacer()
            Toggle("On", isOn: $isOn)
            if isOn {
                Text("On")
                    .foregroundStyle(.green)
            } else {
                Text("Off")
                    .foregroundStyle(.blue)
            }
        }
        .padding(4)
    }
}

struct ListRow: View {
    let number: Int
    @State private var isOn = false

    var body: some View {
        HStack {
            Text("Row \(number)")
            Spacer()
            Toggle("Done", isOn: $isOn)
        }
        .frame(height: 30)
    }
}

struct ContentView: View {
    @State private var counter = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Counter \(counter)") { counter += 1 }
            HStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(0..<300, id: \.self) { number in
                            HeavyRow(number: number)
                        }
                    }
                }
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(0..<1000, id: \.self) { number in
                            ListRow(number: number)
                        }
                    }
                }
            }
        }
        .frame(width: 600, height: 520)
    }
}
