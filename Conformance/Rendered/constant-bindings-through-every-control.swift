import SwiftUI

struct Row: View {
    @Binding var value: Int
    @Binding var item: Item

    var body: some View {
        HStack {
            Text("\(value) \(item.name) \(item.score)")
            Slider(value: $item.score, in: 0...2)
        }
    }
}

struct Item {
    var name: String
    var score: Double
}

struct ContentView: View {
    let base = 3
    let name = "grace"

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle("Always", isOn: .constant(true))
            Toggle(isOn: .constant(base > 5)) {
                Text("Never")
            }
            TextField("Name", text: .constant("Ada"))
            TextField("Upper", text: .constant(name.uppercased()))
            TextField("Notes", text: .constant("one\ntwo"), axis: .vertical)
            Slider(value: .constant(0.25))
            Slider(value: .constant(7), in: 0...10) {
                Text("Level")
            }
            Stepper("Count \(base * 2)", value: .constant(base * 2), in: 0...10)
            Stepper(value: .constant(2.5), step: 0.5) {
                Text("Weight")
            }
            Stepper("Unbounded", value: .constant(4))
            Row(value: .constant(1), item: .constant(Item(name: "fixed", score: 1.5)))
        }
        .padding()
        .frame(width: 320)
    }
}
