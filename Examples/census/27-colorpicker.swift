import SwiftUI

struct ContentView: View {
    @State private var red = 0.3
    @State private var green = 0.6
    @State private var blue = 0.9
    @State private var picked = Color.orange

    var color: Color {
        Color(red: red, green: green, blue: blue)
    }

    var hex: String {
        String(format: "#%02X%02X%02X", Int(red * 255), Int(green * 255), Int(blue * 255))
    }

    var body: some View {
        VStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 16)
                .fill(color)
                .frame(height: 140)
            Text(hex).font(.system(.title, design: .monospaced))
            slider("R", $red, .red)
            slider("G", $green, .green)
            slider("B", $blue, .blue)
            ColorPicker("System picker", selection: $picked)
            Circle().fill(picked).frame(width: 40, height: 40)
        }
        .padding()
    }

    func slider(_ name: String, _ value: Binding<Double>, _ tint: Color) -> some View {
        HStack {
            Text(name).frame(width: 20)
            Slider(value: value)
                .tint(tint)
            Text("\(Int(value.wrappedValue * 255))")
                .frame(width: 40)
        }
    }
}
