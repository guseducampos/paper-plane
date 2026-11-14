import SwiftUI

struct Swatch: Hashable {
    let name: String
    let color: Color
    let font: Font
    let angle: Angle
}

struct ContentView: View {
    let swatches = [
        Swatch(name: "one", color: .red, font: .headline, angle: .degrees(0)),
        Swatch(name: "two", color: .blue, font: .caption, angle: .degrees(10)),
    ]
    var body: some View {
        VStack {
            ForEach(swatches, id: \.name) { swatch in
                Text(swatch.name).font(swatch.font).foregroundStyle(swatch.color).rotationEffect(swatch.angle)
            }
        }
        .padding()
    }
}
