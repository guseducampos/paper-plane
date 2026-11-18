import SwiftUI

struct Ring: Shape {
    var progress: Double

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addArc(
            center: CGPoint(x: rect.midX, y: rect.midY),
            radius: min(rect.width, rect.height) / 2 - 6,
            startAngle: .degrees(-90),
            endAngle: .degrees(-90 + 360 * progress),
            clockwise: false
        )
        return path
    }
}

struct ContentView: View {
    @State private var progress = 0.05

    var body: some View {
        VStack(spacing: 16) {
            Button("Advance") {
                progress = progress >= 0.95 ? 0.05 : progress + 0.1
            }
            ZStack {
                Circle()
                    .stroke(.gray.opacity(0.2), lineWidth: 12)
                Ring(progress: progress)
                    .stroke(.blue, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                Text("\(Int(progress * 100))%")
                    .font(.title.bold())
            }
            .frame(width: 160, height: 160)
        }
        .padding()
    }
}
