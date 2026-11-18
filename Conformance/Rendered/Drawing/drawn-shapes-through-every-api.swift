import SwiftUI

struct Badge: Shape {
    var corner: Double

    func path(in rect: CGRect) -> Path {
        Path(roundedRect: rect, cornerRadius: corner)
    }
}

struct Notch: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - 10))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Text("NEW")
                .font(.caption.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Badge(corner: 8).fill(.red))
            Text("in a shape")
                .padding(8)
                .background(.yellow, in: Notch())
            Text("overlay")
                .padding(8)
                .overlay(Badge(corner: 6).stroke(.blue, lineWidth: 2))
            Text("overlay in")
                .padding(8)
                .overlay(.green.opacity(0.3), in: Notch())
            Color.orange
                .frame(width: 120, height: 40)
                .clipShape(Notch())
            Color.purple
                .frame(width: 120, height: 40)
                .clipShape(Path(ellipseIn: CGRect(x: 0, y: 0, width: 120, height: 40)))
            Color.teal
                .frame(width: 120, height: 40)
                .clipShape(Circle().trim(from: 0, to: 0.5))
            Color.pink
                .frame(width: 120, height: 30)
                .mask(Notch())
            Button {
            } label: {
                Notch()
                    .fill(.indigo)
                    .frame(width: 60, height: 24)
            }
            .contentShape(Notch())
            Notch()
                .fill(.gray)
                .frame(width: 60, height: 24)
                .rotationEffect(.degrees(10))
                .opacity(0.7)
                .shadow(radius: 2)
        }
        .padding()
    }
}
