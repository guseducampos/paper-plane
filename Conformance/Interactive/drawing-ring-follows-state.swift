import SwiftUI

struct Ring: Shape {
    var progress: Double

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addArc(
            center: CGPoint(x: rect.midX, y: rect.midY),
            radius: min(rect.width, rect.height) / 2 - 4,
            startAngle: .degrees(-90),
            endAngle: .degrees(-90 + 360 * progress),
            clockwise: false
        )
        return path
    }
}

struct ContentView: View {
    @State private var progress = 0.1

    var body: some View {
        VStack(spacing: 12) {
            Ring(progress: progress)
                .stroke(progress > 0.5 ? Color.green : Color.orange, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .frame(width: 80, height: 80)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(.blue, lineWidth: 4)
                .frame(width: 40, height: 40)
            Button("Advance") {
                progress = min(progress + 0.3, 1)
                print(progress)
            }
        }
        .padding()
    }
}
