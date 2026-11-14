import SwiftUI
import Charts

struct ContentView: View {
    let tint: Color = .indigo
    let shade = Color.black.opacity(0.4)
    let still: Angle = .zero
    let tilt = Angle.degrees(-15)

    var body: some View {
        VStack(spacing: 10) {
            tint.opacity(0.5).frame(width: 40, height: 20)
            Text("Shadowed")
                .foregroundColor(tint)
                .shadow(color: shade, radius: 2, x: 1, y: 1)
            Text("Overlay")
                .padding(4)
                .overlay(tint.opacity(0.2))
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(tint, lineWidth: 3)
                .frame(width: 60, height: 30)
                .rotationEffect(still)
            Image(systemName: "star.fill")
                .foregroundStyle(tint)
                .rotationEffect(tilt)
            Chart {
                BarMark(x: .value("Day", "Mon"), y: .value("Count", 3))
                    .foregroundStyle(tint)
                BarMark(x: .value("Day", "Tue"), y: .value("Count", 5))
                    .foregroundStyle(shade)
            }
            .frame(height: 80)
        }
        .padding()
        .frame(width: 220)
    }
}
