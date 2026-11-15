import SwiftUI

struct ContentView: View {
    @State private var red = 0.5
    @State private var on = false
    @State private var name = "Ada"

    private func slider(_ title: String, _ value: Binding<Double>, _ tint: Color) -> some View {
        HStack {
            Text(title)
            Slider(value: value, in: 0...1).tint(tint)
            Text("\(value.wrappedValue)")
        }
        .frame(width: 260)
    }

    private func toggle(_ isOn: Binding<Bool>) -> some View {
        Toggle("Switch \(isOn.wrappedValue)", isOn: isOn)
    }

    private func field(_ text: Binding<String>) -> some View {
        VStack {
            TextField("Name", text: text)
            Text("Hello \(text.wrappedValue)")
        }
        .frame(width: 200)
    }

    private func counter(_ value: Binding<Double>) -> some View {
        Button("More \(value.wrappedValue)") { value.wrappedValue += 0.25 }
    }

    var body: some View {
        VStack {
            toggle($on)
            field($name)
            slider("Red", $red, .red)
            slider("Fixed", .constant(0.25), .blue)
            counter($red)
            Button("Reset") {
                red = 0.5
                on = false
                name = ""
            }
            Text("\(red) \(on) \(name)")
        }
        .padding()
    }
}
