import SwiftUI

struct ContentView: View {
    @State private var on = true

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("System 24").font(.system(size: 24))
            Text("System bold").font(.system(size: 18, weight: .bold))
            Text("Rounded title").font(.system(.title, design: .rounded))
            Text("Title bold").font(.title.bold())
            Text("Headline italic digits 123").font(.headline.italic().monospacedDigit())
            Text("Qualified").font(Font.system(size: 15, weight: .semibold, design: .monospaced))
            Text("Body heavy").font(.body.weight(.heavy))
            Text("Opacity").foregroundStyle(Color.red.opacity(0.5))
            Text("Implicit opacity").foregroundStyle(.blue.opacity(0.4))
            Text("RGB").foregroundColor(Color(red: 0.2, green: 0.5, blue: 0.8))
            Text("HSB").foregroundStyle(Color(hue: 0.3, saturation: 0.8, brightness: 0.7))
            Text("White").padding(4).background(Color(white: 0.85))
            Text("Soft background").padding(4).background(Color.blue.opacity(0.2))
            Toggle("Tinted", isOn: $on).tint(.red.opacity(0.6))
            Toggle("Tinted qualified", isOn: $on).tint(Color.green.opacity(0.7))
            HStack {
                Text("Rotated").rotationEffect(.degrees(15))
                Text("Radians").rotationEffect(Angle(radians: 0.3))
                Text("Angle").rotationEffect(Angle(degrees: -10))
            }
            Color(red: 0.9, green: 0.4, blue: 0.1).frame(height: 12)
        }
        .padding()
    }
}
