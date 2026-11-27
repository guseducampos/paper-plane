import SwiftUI

@Observable
final class Model {
    var x: CGFloat = 100
    var y: CGFloat = 100
}

struct ContentView: View {
    @State private var model = Model()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            bar(model.x)
                .onChange(of: model.x) { old, new in print("x changed", old, new) }
            bar(model.y)
                .onChange(of: model.y) { old, new in print("y changed", old, new) }
            bar((model.x + model.y) / 2)
            Button("Outside then inside") {
                model.y = flipped(model.y)
                withAnimation(.linear(duration: 0.5)) { model.x = flipped(model.x) }
            }
            Button("Inside then outside") {
                withAnimation(.linear(duration: 0.5)) { model.x = flipped(model.x) }
                model.y = flipped(model.y)
            }
            Button("Written inside then outside") {
                let target = flipped(model.x)
                withAnimation(.linear(duration: 2)) { model.x = 150 }
                model.x = target
            }
        }
        .padding()
        .frame(width: 360, alignment: .leading)
    }

    func flipped(_ width: CGFloat) -> CGFloat {
        width == 100 ? 200 : 100
    }

    func bar(_ width: CGFloat) -> some View {
        Color.blue
            .frame(width: width, height: 8)
            .frame(width: 320, alignment: .leading)
    }
}
