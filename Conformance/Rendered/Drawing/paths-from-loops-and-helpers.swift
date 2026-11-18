import SwiftUI

func wave(width: Double, height: Double, cycles: Int) -> Path {
    var path = Path()
    path.move(to: CGPoint(x: 0, y: height / 2))
    let steps = 60
    for step in 1...steps {
        let x = width * Double(step) / Double(steps)
        let angle = Double(step) / Double(steps) * Double(cycles) * 2 * Double.pi
        path.addLine(to: CGPoint(x: x, y: height / 2 + sin(angle) * height / 3))
    }
    return path
}

struct ContentView: View {
    let values: [Double] = [3, 8, 5, 12, 7, 15, 10, 18, 14, 20]

    var sparkline: Path {
        var path = Path()
        let maximum = values.max() ?? 1
        for (index, value) in values.enumerated() {
            let point = CGPoint(x: Double(index) * 20, y: 60 - value / maximum * 60)
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        return path
    }

    func bars(count: Int) -> Path {
        Path { path in
            for index in 0..<count {
                path.addRect(CGRect(x: index * 14, y: 40 - index * 4, width: 10, height: index * 4))
            }
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            wave(width: 200, height: 60, cycles: 2)
                .stroke(.blue, lineWidth: 2)
                .frame(width: 200, height: 60)
            sparkline
                .stroke(.green, lineWidth: 2)
                .frame(width: 190, height: 60)
            let filled = bars(count: 8)
            filled.fill(.orange)
                .frame(width: 120, height: 40)
            ForEach(1..<4) { level in
                Path(ellipseIn: CGRect(x: 0, y: 0, width: level * 30, height: 20))
                    .fill(level == 2 ? Color.red : Color.gray)
                    .frame(width: 100, height: 20)
            }
        }
        .padding()
    }
}
