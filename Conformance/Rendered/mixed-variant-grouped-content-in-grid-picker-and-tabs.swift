import SwiftUI

struct Table2<Extra, Content: View>: View {
    let extra: Extra
    @ViewBuilder let content: () -> Content

    var body: some View {
        Grid(alignment: .leading) {
            content()
        }
    }
}

struct Choices<Extra, Content: View>: View {
    let extra: Extra
    @Binding var selection: Int
    @ViewBuilder let content: () -> Content

    var body: some View {
        Picker("Size", selection: $selection) {
            content()
        }
        .pickerStyle(.radioGroup)
    }
}

struct Tabs<Extra, Content: View>: View {
    let extra: Extra
    @ViewBuilder let content: () -> Content

    var body: some View {
        TabView {
            content()
        }
    }
}

struct ContentView: View {
    @State private var size = 1

    var body: some View {
        VStack(spacing: 10) {
            Table2(extra: 0) {
                GridRow { Text("Name"); Text("Value") }
                GridRow { Text("Width"); Text("12") }
            }
            Choices(extra: 0, selection: $size) {
                Text("Small").tag(0)
                Text("Medium").tag(1)
                Text("Large").tag(2)
            }
            Tabs(extra: 0) {
                Text("One").tabItem { Text("First") }
                Text("Two").tabItem { Text("Second") }
            }
            .frame(height: 80)
        }
        .frame(width: 260)
    }
}
