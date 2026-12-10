import SwiftUI

struct ContentView: View {
    @State private var accent = Color.blue

    var body: some View {
        Canvas { context, size in
            let rect = CGRect(x: 10, y: 10, width: size.width - 20, height: size.height - 20)
            context.fill(Path(roundedRect: rect, cornerRadius: 12), with: .color(accent.opacity(0.25)))
            context.stroke(
                Path(roundedRect: rect, cornerRadius: 12),
                with: .color(accent),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [6, 4])
            )

            var badge = context
            badge.opacity = 0.85
            badge.translateBy(x: size.width / 2, y: size.height / 2)
            badge.rotate(by: .degrees(30))
            let box = CGRect(x: -18, y: -18, width: 36, height: 36)
            badge.fill(Path(box), with: .color(.orange))

            context.drawLayer { layer in
                layer.clip(to: Path(ellipseIn: CGRect(x: 16, y: 16, width: 40, height: 40)))
                layer.fill(Path(CGRect(x: 16, y: 16, width: 40, height: 40)), with: .color(.green))
            }

            var line = Path()
            line.move(to: CGPoint(x: 14, y: size.height - 14))
            line.addLine(to: CGPoint(x: size.width - 14, y: 14))
            context.stroke(line, with: .color(.purple), lineWidth: 2.5)

            context.draw(
                Text("Canvas").font(.caption).bold(),
                at: CGPoint(x: size.width / 2, y: size.height - 16),
                anchor: .center
            )
        }
        .frame(width: 180, height: 140)
    }
}
