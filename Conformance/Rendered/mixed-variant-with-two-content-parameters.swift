import SwiftUI

struct Row<Extra, Label: View, Trailing: View>: View {
    let extra: Extra
    @ViewBuilder var label: () -> Label
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack {
            label()
            Spacer()
            trailing()
        }
        .padding(.horizontal)
    }
}

struct Section2<Content>: View where Content: View {
    let header: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading) {
            Text(header).font(.caption).foregroundStyle(.secondary)
            content()
        }
    }
}

struct ContentView: View {
    var body: some View {
        Section2(header: "Settings") {
            Row(extra: 0) {
                Text("Volume")
            } trailing: {
                Text("80%").monospacedDigit()
            }
            Row(extra: 0, label: { Label("Wi-Fi", systemImage: "wifi") }, trailing: { Image(systemName: "checkmark") })
        }
        .frame(width: 260)
    }
}
