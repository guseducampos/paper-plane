import SwiftUI

struct ContentView: View {
    @State private var isOn = true
    @State private var name = ""
    let stored = Text("stored").italic()

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button("Go \(Text("now").bold())") {}
            Toggle("On \(Text("x").italic())", isOn: $isOn)
            TextField("Name \(Text("req").bold())", text: $name)
            Label("Tag \(stored)", systemImage: "tag")
            Text("plain").accessibilityLabel("Read \(Text("me").bold())")
            GroupBox("Box \(stored)") { Text("inside") }
        }
        .padding()
        .frame(width: 260)
    }
}
