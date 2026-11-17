import SwiftUI

struct Card: ViewModifier {
    var tint: Color = .blue

    func body(content: Content) -> some View {
        content
            .padding()
            .background(tint.opacity(0.2), in: .rect(cornerRadius: 8))
    }
}

struct Captioned: ViewModifier {
    let caption: String

    func body(content: Content) -> some View {
        VStack(spacing: 2) {
            content
            Text(caption)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

extension View {
    func card() -> some View {
        modifier(Card())
    }

    func cardStyle(_ color: Color) -> some View {
        padding(4).border(color)
    }

    func captioned(_ caption: String) -> some View {
        self
            .modifier(Captioned(caption: caption))
            .card()
    }

    @ViewBuilder
    func badged(_ count: Int) -> some View {
        HStack {
            self
            Text("\(count)")
                .padding(4)
                .background(Color.red.opacity(0.3), in: .capsule)
        }
    }
}

struct ContentView: View {
    let names = ["Ada", "Grace"]

    var body: some View {
        VStack(spacing: 8) {
            Text("One").modifier(Card(tint: .green))
            Text("Two").card()
            Text("Three").cardStyle(.red)
            Image(systemName: "star").captioned("Starred")
            ForEach(names, id: \.self) { name in
                Text(name).badged(name.count)
            }
        }
        .padding()
    }
}
