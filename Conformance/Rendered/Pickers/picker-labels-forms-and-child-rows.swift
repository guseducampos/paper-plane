import SwiftUI

enum Theme: String, CaseIterable, Identifiable {
    case light, dark, auto

    var id: Self { self }
}

struct Fruit: Identifiable {
    let id = UUID()
    let name: String

    static let all = [Fruit(name: "Apple"), Fruit(name: "Pear"), Fruit(name: "Plum")]
}

struct FruitRows: View {
    var body: some View {
        ForEach(Fruit.all) { fruit in
            Text(fruit.name)
        }
    }
}

struct ContentView: View {
    @State private var theme = Theme.auto
    @State private var fruit = Fruit.all[1].id
    @State private var count = 2
    let title = "Count"

    var body: some View {
        Form {
            Picker("Theme", selection: $theme) {
                ForEach(Theme.allCases) { theme in
                    Text(theme.rawValue.capitalized)
                }
            }
            Picker(selection: $fruit) {
                FruitRows()
            } label: {
                Label("Fruit", systemImage: "leaf")
            }
            .pickerStyle(.radioGroup)
            Picker(title, selection: $count) {
                ForEach(1..<4) { number in
                    Text("\(number) items")
                }
            }
            .pickerStyle(.segmented)
            Picker("Menu \(count)", selection: $count) {
                Text("One").tag(1)
                Text("Two").tag(2)
            }
            .pickerStyle(.menu)
        }
        .formStyle(.columns)
        .padding()
        .frame(width: 380)
    }
}
