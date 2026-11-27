import SwiftUI

@Observable
final class Model {
    var x: CGFloat = 100
    var y: CGFloat = 100
}

struct ContentView: View {
    @State private var model = Model()
    @State private var c: CGFloat = 100
    @State private var d: CGFloat = 100
    @State private var e: CGFloat = 100
    @State private var f: CGFloat = 100
    @State private var shown = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            bar(c).animation(.linear(duration: 2), value: c)
            bar(d)
            ZStack(alignment: .leading) {
                if shown {
                    Color.green.frame(width: 200, height: 8).transition(.opacity)
                }
            }
            .frame(width: 320, height: 8, alignment: .leading)
            bar(model.x)
            bar(model.y)
            bar(e)
                .onChange(of: e) { f = flipped(f) }
            bar(f)
            Button("Implicit, plain change") {
                c = flipped(c)
            }
            Button("Implicit inside a shorter animation") {
                withAnimation(.linear(duration: 0.5)) { c = flipped(c) }
            }
            Button("Insert inside, other outside") {
                withAnimation(.linear(duration: 0.5)) { shown.toggle() }
                d = flipped(d)
            }
            Button("Remove outside, other inside") {
                shown.toggle()
                withAnimation(.linear(duration: 0.5)) { d = flipped(d) }
            }
            Button("Insert inside a long animation") {
                withAnimation(.linear(duration: 2)) { shown.toggle() }
            }
            Button("Observable inside and outside") {
                withAnimation(.linear(duration: 0.5)) { model.x = flipped(model.x) }
                model.y = flipped(model.y)
            }
            Button("Change observer after an animated change") {
                withAnimation(.linear(duration: 2)) { e = flipped(e) }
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
