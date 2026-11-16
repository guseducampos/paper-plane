import SwiftUI

struct Person: Identifiable {
    let id: Int
    var name: String
}

enum Mode: String, CaseIterable {
    case light, dark, auto
}

struct Row: View {
    let person: Person

    var body: some View {
        Text("Row \(person.name)")
    }
}

struct ContentView: View {
    @State private var people = [Person(id: 1, name: "Ada"), Person(id: 2, name: "Grace")]
    @State private var mode = Mode.dark

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading) {
                ForEach(people) { Text($0.name) }
                ForEach(0..<3) { Text("Index \($0)") }
                ForEach(people.map(\.name), id: \.self) {
                    Text($0.uppercased())
                }
                ForEach($people) { TextField("Name", text: $0.name) }
            }
            List(people) { Row(person: $0) }
                .frame(width: 140, height: 120)
            Picker("Mode", selection: $mode) {
                ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.radioGroup)
        }
        .padding()
    }
}
