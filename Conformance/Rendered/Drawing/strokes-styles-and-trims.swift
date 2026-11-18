import SwiftUI

struct ContentView: View {
    let progress = 0.7

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(.blue, lineWidth: 8)
                    .rotationEffect(.degrees(-90))
                    .frame(width: 60, height: 60)
                Circle()
                    .trim(from: 0.25, to: 0.9)
                    .stroke(.green, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .frame(width: 60, height: 60)
                RoundedRectangle(cornerRadius: 10)
                    .trim(to: 0.6)
                    .fill(.orange)
                    .frame(width: 60, height: 60)
                Capsule()
                    .stroke(lineWidth: 3)
                    .frame(width: 60, height: 30)
            }
            Path { path in
                path.move(to: CGPoint(x: 0, y: 10))
                path.addLine(to: CGPoint(x: 200, y: 10))
            }
            .stroke(style: StrokeStyle(lineWidth: 2, dash: [6]))
            .foregroundColor(.gray)
            .frame(width: 200, height: 20)
            Path { path in
                path.move(to: CGPoint(x: 10, y: 40))
                path.addLine(to: CGPoint(x: 60, y: 5))
                path.addLine(to: CGPoint(x: 110, y: 40))
            }
            .stroke(.red, style: StrokeStyle(lineWidth: 8, lineCap: .square, lineJoin: .bevel, miterLimit: 4, dash: [10, 4, 2, 4], dashPhase: 3))
            .frame(width: 120, height: 45)
            Path(ellipseIn: CGRect(x: 0, y: 0, width: 80, height: 40))
                .trim(from: 0.1, to: 0.6)
                .stroke(Color.purple, lineWidth: 4)
                .frame(width: 80, height: 40)
            Rectangle()
                .stroke(style: StrokeStyle(lineWidth: 2, lineJoin: CGLineJoin.round, dash: [3, 3]))
                .frame(width: 80, height: 30)
            Path { $0.addLines([CGPoint(x: 0, y: 30), CGPoint(x: 40, y: 0), CGPoint(x: 80, y: 30)]) }
                .stroke(.teal, style: StrokeStyle(lineWidth: 5, lineJoin: .round), antialiased: false)
                .frame(width: 80, height: 30)
        }
        .padding()
    }
}
