import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("Rounded container")
                .padding()
                .background(.yellow)
                .containerShape(RoundedRectangle(cornerRadius: 12))
            Text("Rect container")
                .padding()
                .background(.orange)
                .containerShape(.rect(cornerRadius: 8))
            Button("Small") {}
                .controlSize(.small)
            Button("Sized") {}
                .buttonSizing(.flexible)
            Label("Spaced", systemImage: "star")
                .labelIconToTitleSpacing(20)
            Label("Reserved", systemImage: "star")
                .labelReservedIconWidth(40)
            ConcentricRectangle()
                .fill(.blue)
                .frame(width: 80, height: 30)
            Text("Mixed")
                .foregroundStyle(Color.red.mix(with: .blue, by: 0.5))
            Text("Caps")
                .font(.body.smallCaps())
        }
        .padding()
    }
}
