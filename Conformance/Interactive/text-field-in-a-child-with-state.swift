import SwiftUI

struct Field: View {
    let label: String
    @State private var text = ""

    var body: some View {
        VStack {
            TextField(label, text: $text)
            Text("\(label): \(text)")
        }
    }
}

struct ContentView: View {
    @State private var showsSecond = true

    var body: some View {
        VStack {
            Toggle("Second field", isOn: $showsSecond)
            Field(label: "First")
            if showsSecond {
                Field(label: "Second")
            }
        }
        .frame(width: 240)
    }
}
