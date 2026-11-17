import SwiftUI

struct ContentView: View {
    @State private var plain = 0.37
    @State private var stepped = 0.4
    @State private var wide = 37.0

    var body: some View {
        VStack(spacing: 16) {
            Slider(value: $plain, in: 0...1)
            Slider(value: $stepped, in: 0...1, step: 0.2)
            Slider(value: $wide, in: 0...100)
            Text("\(plain, specifier: "%.2f") \(stepped, specifier: "%.2f") \(wide, specifier: "%.0f")")
        }
        .padding()
        .frame(width: 320)
    }
}
