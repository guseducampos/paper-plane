import SwiftUI

enum Level: Int, CaseIterable, Identifiable {
    case low
    case high

    var id: Int { rawValue }
}

func faded(_ level: Double) -> Color {
    Color.blue.opacity(level)
}

struct ContentView: View {
    let font: Font = .body
    let still = Angle.degrees(20)
    let large = true

    func shade(for level: Level) -> Color {
        level == .low ? .green : .red
    }

    var body: some View {
        VStack(spacing: 8) {
            faded(0.5).frame(width: 40, height: 20)
            shade(for: .high).frame(width: 40, height: 20)
            Text("Mixed").font(large ? .title : font)
            Text("Bold").font(font.bold())
            Image(systemName: "paintpalette.fill")
                .foregroundStyle(.red)
                .hueRotation(still)
            ForEach(Level.allCases, id: \.id) { level in
                Text("Level \(level.rawValue)").foregroundStyle(shade(for: level))
            }
        }
        .padding()
        .frame(width: 200)
    }
}
