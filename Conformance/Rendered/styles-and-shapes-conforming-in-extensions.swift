import SwiftUI

struct Wedge {
    let inset: Double
}

extension Wedge: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + inset, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.minY + inset))
        path.addLine(to: CGPoint(x: rect.maxX - inset, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct Outlined {}

extension Outlined: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
        Text("styled").font(.caption)
    }
}

struct Iconic {}

extension Iconic: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.icon
        configuration.title
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Wedge(inset: 4).fill(.orange).frame(width: 60, height: 40)
            Button("Press") {}.buttonStyle(Outlined())
            Label("Star", systemImage: "star").labelStyle(Iconic())
        }
        .padding()
    }
}
