import SwiftUI

func addTick(to path: inout Path, at x: Double, height: Double) {
    path.move(to: CGPoint(x: x, y: 0))
    path.addLine(to: CGPoint(x: x, y: height))
}

func addTicks(to path: inout Path, count: Int, spacing: Double) {
    for index in 0..<count {
        addTick(to: &path, at: Double(index) * spacing, height: index % 2 == 0 ? 20 : 10)
    }
}

struct Ruler: Shape {
    var marks: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        addTicks(to: &path, count: marks, spacing: rect.width / Double(max(marks - 1, 1)))
        return path
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 16) {
            Ruler(marks: 11)
                .stroke(.blue, lineWidth: 2)
                .frame(width: 200, height: 20)
            Path { path in
                addTicks(to: &path, count: 6, spacing: 30)
            }
            .stroke(.red, lineWidth: 3)
            .frame(width: 160, height: 20)
        }
        .padding()
    }
}
