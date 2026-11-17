import SwiftUI

struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.title
            configuration.icon
        }
    }
}

struct BadgeLabelStyle: LabelStyle {
    var tint: Color = .orange

    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 2) {
            configuration.icon
                .foregroundStyle(tint)
            configuration.title
                .font(.caption)
        }
        .padding(6)
        .background(tint.opacity(0.15), in: .rect(cornerRadius: 6))
    }
}

extension LabelStyle where Self == TrailingIconLabelStyle {
    static var trailingIcon: Self { Self() }
}

struct PillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(configuration.isPressed ? Color.gray : Color.blue, in: Capsule())
            .foregroundStyle(.white)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
    }
}

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Trailing", systemImage: "clock")
                .labelStyle(.trailingIcon)
            HStack {
                Label("One", systemImage: "star")
                Label("Two", systemImage: "heart")
            }
            .labelStyle(BadgeLabelStyle(tint: .purple))
            Label("Default badge", systemImage: "bell")
                .labelStyle(BadgeLabelStyle())
            Button("Pill") {}
                .buttonStyle(PillButtonStyle())
            HStack {
                Button("A") {}
                Button("B") {}
            }
            .buttonStyle(PillButtonStyle())
            Text(Duration.seconds(125), format: .time(pattern: .minuteSecond))
            Text(Duration.seconds(3_725), format: .time(pattern: .hourMinuteSecond))
            Text(Duration.seconds(5_400.0), format: .time(pattern: .hourMinute))
        }
        .padding()
    }
}
