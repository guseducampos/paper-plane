import SwiftUI

struct MenuChoices<Extra, Content: View>: View {
    let extra: Extra
    @Binding var selection: Int
    @ViewBuilder let content: () -> Content

    var body: some View {
        Picker("Size", selection: $selection) {
            content()
        }
        .pickerStyle(.menu)
    }
}

struct Actions<Extra, Items: View>: View {
    let extra: Extra
    let title: String
    @ViewBuilder let items: () -> Items

    var body: some View {
        Menu(title) {
            items()
        }
    }
}

struct ContentView: View {
    @State private var size = 2

    var body: some View {
        VStack(spacing: 10) {
            MenuChoices(extra: 0, selection: $size) {
                Text("Small").tag(0)
                Text("Medium").tag(1)
                Text("Large").tag(2)
            }
            Actions(extra: 0, title: "Actions") {
                Button("Copy") {}
                Divider()
                Button("Paste") {}
            }
        }
        .frame(width: 240)
    }
}
