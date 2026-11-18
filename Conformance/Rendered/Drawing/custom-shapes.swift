import SwiftUI

struct Ring: Shape {
    var progress: Double

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addArc(
            center: CGPoint(x: rect.midX, y: rect.midY),
            radius: min(rect.width, rect.height) / 2,
            startAngle: .degrees(-90),
            endAngle: .degrees(-90 + 360 * progress),
            clockwise: false
        )
        return path
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

struct Wave: Shape {
    var amplitude: Double
    var cycles: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))
        for step in 0...40 {
            let x = rect.width * Double(step) / 40
            let y = rect.midY + sin(Double(step) / 40 * Double(cycles) * 2 * Double.pi) * amplitude
            path.addLine(to: CGPoint(x: x, y: y))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

struct ContentView: View {
    let levels = [0.2, 0.5, 0.9]

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Ring(progress: 0.75)
                    .stroke(.blue, lineWidth: 6)
                    .frame(width: 60, height: 60)
                Triangle()
                    .fill(.orange)
                    .frame(width: 60, height: 50)
                Triangle()
                    .trim(from: 0, to: 0.5)
                    .stroke(.red, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 60, height: 50)
                Triangle()
                    .frame(width: 40, height: 40)
            }
            HStack(spacing: 8) {
                ForEach(levels.indices, id: \.self) { index in
                    Ring(progress: levels[index])
                        .stroke(levels[index] > 0.5 ? Color.green : Color.gray, lineWidth: 4)
                        .frame(width: 40, height: 40)
                }
            }
            Wave(amplitude: 8, cycles: 2)
                .fill(.teal)
                .frame(width: 200, height: 50)
            Text("Boarding")
                .padding(10)
                .background(Triangle().fill(.yellow))
                .overlay(Line().stroke(style: StrokeStyle(lineWidth: 1, dash: [3])).foregroundColor(.gray))
            Rectangle()
                .fill(.purple)
                .frame(width: 80, height: 60)
                .clipShape(Triangle())
        }
        .padding()
    }
}
