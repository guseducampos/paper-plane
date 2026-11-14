import SwiftUI

struct Controls: View {
    @State private var on = true
    @State private var count = 2

    var body: some View {
        HStack {
            Button("Go") { }
            Menu("Menu") { Text("a") }
            Toggle("T", isOn: $on).toggleStyle(.button)
            ControlGroup { Button("A") { }; Button("B") { } }
            Stepper("\(count)", value: $count)
        }
    }
}

struct Plain: View {
    @State private var on = true

    var body: some View {
        HStack {
            Toggle("T", isOn: $on)
            Label("L", systemImage: "star")
        }
    }
}

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Controls().buttonStyle(.bordered)
            Controls().buttonStyle(.borderedProminent)
            Controls().buttonStyle(.borderless)
            Controls().buttonStyle(.plain)
            Controls().buttonStyle(.link)
            Controls().buttonStyle(.accessoryBar)
            Controls().buttonStyle(.accessoryBarAction)
            Plain().toggleStyle(.switch).labelStyle(.iconOnly)
            Plain().toggleStyle(.checkbox).labelStyle(.titleOnly)
        }
        .padding()
    }
}
