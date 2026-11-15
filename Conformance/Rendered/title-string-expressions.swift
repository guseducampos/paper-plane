import SwiftUI

struct ContentView: View {
    @State private var done = true
    let first = "Ada"
    let last = "**Lovelace**"
    let note: String? = nil
    let other: String? = "_set_"
    let names = ["**a**", "b"]
    let count = 3

    func format(_ value: Double) -> String {
        "**\(value)**"
    }

    var body: some View {
        VStack {
            Text(done ? last : "**x**")
            Text(done ? "**x**" : last)
            Text(first + " " + last)
            Text(last.uppercased())
            Text(names.joined(separator: ", "))
            Text(String(count))
            Text(format(1.5))
            Text(note ?? "**None**")
            Text(other ?? "**None**")
            Button(first + "**!**") { }
            Label(done ? last : "Off", systemImage: "power")
            Toggle(note ?? "**B**", isOn: $done)
        }
    }
}
