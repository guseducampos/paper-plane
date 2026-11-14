import SwiftUI

enum Mood {
    case calm
    case busy
    case alert

    var color: Color {
        switch self {
        case .calm: return .green
        case .busy: return Color.orange.opacity(0.8)
        case .alert: return Color(red: 0.9, green: 0.1, blue: 0.2)
        }
    }
}

struct Badge: View {
    let title: String
    let tint: Color
    var font: Font = .caption

    var body: some View {
        Text(title)
            .font(font)
            .foregroundStyle(tint)
            .padding(6)
            .background(tint.opacity(0.15))
    }
}

func headline(large: Bool) -> Font {
    large ? .title2.bold() : .headline
}

struct ContentView: View {
    let palette: [Color] = [.red, .blue, Color.purple, Color(white: 0.4)]
    let turn = Angle.degrees(30)
    @State private var isOn = true

    var accent: Color { Color.teal }

    var body: some View {
        let mood = Mood.busy
        let swatch: Color = palette.count > 3 ? .mint : .pink
        VStack(alignment: .leading, spacing: 8) {
            Text("Values").font(headline(large: true))
            Text("Small").font(headline(large: false))
            Badge(title: "Calm", tint: Mood.calm.color)
            Badge(title: "Busy", tint: mood.color, font: .body)
            Badge(title: "Alert", tint: Mood.alert.color)
            HStack {
                ForEach(palette.indices, id: \.self) { index in
                    Circle().fill(palette[index]).frame(width: 20, height: 20)
                }
                swatch.frame(width: 20, height: 20)
                accent
                    .frame(width: 20, height: 20)
                    .rotationEffect(turn)
            }
            Toggle("Tinted", isOn: $isOn).tint(accent)
            Rectangle().fill(swatch).frame(height: 8)
        }
        .padding()
        .frame(width: 260)
    }
}
