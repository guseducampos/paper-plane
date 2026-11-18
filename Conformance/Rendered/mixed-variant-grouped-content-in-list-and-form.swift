import SwiftUI

struct Rows<Extra, Content: View>: View {
    let extra: Extra
    @ViewBuilder let content: () -> Content

    var body: some View {
        List {
            content()
        }
    }
}

struct Fields<Extra, Content: View>: View {
    let extra: Extra
    @ViewBuilder let content: () -> Content

    var body: some View {
        Form {
            content()
        }
    }
}

struct ContentView: View {
    @State private var on = true

    var body: some View {
        HStack {
            Rows(extra: 0) {
                Text("First")
                Text("Second")
                if on {
                    Text("Third")
                }
            }
            Fields(extra: 0) {
                Toggle("Enabled", isOn: $on)
                Text("Detail")
            }
        }
        .frame(width: 420, height: 200)
    }
}
