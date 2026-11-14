import SwiftUI

struct Swatch: View {
    let name: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 8)
                .fill(color)
                .frame(width: 48, height: 48)
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.black.opacity(0.1), lineWidth: 1)
                }
            Text(name)
                .font(.caption2)
        }
    }
}

struct ContentView: View {
    let names = ["Primary", "Accent", "Warn", "Calm"]
    let colors: [Color] = [.blue, .purple, .orange, Color(red: 0.2, green: 0.7, blue: 0.6)]

    var body: some View {
        VStack(spacing: 12) {
            Text("Palette").font(.headline)
            HStack(spacing: 12) {
                ForEach(names.indices, id: \.self) { index in
                    Swatch(name: names[index], color: colors[index])
                }
            }
            HStack(spacing: 0) {
                ForEach(0..<10) { step in
                    colors[0].opacity(Double(step + 1) / 10)
                        .frame(width: 24, height: 16)
                }
            }
        }
        .padding()
    }
}
