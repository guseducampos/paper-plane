import SwiftUI

struct Tick: Shape {
    static let inset = 4.0
    static let corner = Tick.inset * 2

    func path(in rect: CGRect) -> Path {
        Path(roundedRect: rect.insetBy(dx: Tick.inset, dy: Tick.inset), cornerRadius: Tick.corner)
    }
}

enum Palette {
    static let widths = [20.0, 40.0, 60.0]
}

struct Ladder: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for (index, width) in Palette.widths.enumerated() {
            path.addRect(CGRect(x: rect.minX, y: rect.minY + Double(index) * 14, width: width, height: 10))
        }
        return path
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Tick().fill(.blue).frame(width: 80, height: 40)
            Ladder().fill(.orange).frame(width: 80, height: 40)
        }
        .padding()
    }
}
