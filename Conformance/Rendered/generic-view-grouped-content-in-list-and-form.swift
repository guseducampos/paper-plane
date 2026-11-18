import SwiftUI

struct Rows<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        List {
            content()
        }
    }
}

struct Fields<Content: View>: View {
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
            Rows {
                Text("First")
                Text("Second")
                if on {
                    Text("Third")
                }
            }
            Fields {
                Toggle("Enabled", isOn: $on)
                Text("Detail")
            }
        }
        .frame(width: 420, height: 200)
    }
}
