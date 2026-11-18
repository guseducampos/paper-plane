import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Path { path in
                path.move(to: CGPoint(x: 10, y: 10))
                path.addLine(to: CGPoint(x: 110, y: 10))
                path.addLine(to: CGPoint(x: 60, y: 70))
                path.closeSubpath()
            }
            .fill(.orange)
            .frame(width: 120, height: 80)
            Path { path in
                path.move(to: CGPoint(x: 0, y: 40))
                path.addQuadCurve(to: CGPoint(x: 120, y: 40), control: CGPoint(x: 60, y: -20))
                path.addCurve(to: CGPoint(x: 0, y: 40), control1: CGPoint(x: 90, y: 90), control2: CGPoint(x: 30, y: 90))
            }
            .stroke(.purple, lineWidth: 2)
            .frame(width: 120, height: 80)
            Path { path in
                path.addArc(center: CGPoint(x: 40, y: 40), radius: 30, startAngle: .degrees(0), endAngle: .degrees(270), clockwise: false)
                path.addArc(center: CGPoint(x: 110, y: 40), radius: 25, startAngle: Angle(radians: 0.5), endAngle: Angle.radians(3), clockwise: true)
            }
            .stroke(.green, lineWidth: 3)
            .frame(width: 150, height: 80)
            Path { path in
                path.addRect(CGRect(x: 0, y: 0, width: 40, height: 30))
                path.addRoundedRect(in: CGRect(x: 50, y: 0, width: 40, height: 30), cornerSize: CGSize(width: 8, height: 12))
                path.addEllipse(in: CGRect(x: 100, y: 0, width: 50, height: 30))
                path.addLines([CGPoint(x: 0, y: 40), CGPoint(x: 75, y: 70), CGPoint(x: 150, y: 40)])
            }
            .stroke(.blue, lineWidth: 2)
            .frame(width: 160, height: 75)
        }
        .padding()
    }
}
