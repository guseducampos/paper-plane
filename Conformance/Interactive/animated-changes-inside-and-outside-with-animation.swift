import SwiftUI

struct ContentView: View {
    @State private var a: CGFloat = 100
    @State private var b: CGFloat = 100

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            bar(a)
            bar(b)
            bar((a + b) / 2)
            Button("Inside then outside") {
                withAnimation(.linear(duration: 0.5)) { a = flipped(a) }
                b = flipped(b)
            }
            Button("Outside then inside") {
                b = flipped(b)
                withAnimation(.linear(duration: 0.5)) { a = flipped(a) }
            }
            Button("Two animations") {
                withAnimation(.linear(duration: 0.5)) { a = flipped(a) }
                withAnimation(.linear(duration: 2)) { b = flipped(b) }
            }
            Button("Nested") {
                withAnimation(.linear(duration: 2)) {
                    a = flipped(a)
                    withAnimation(.linear(duration: 0.5)) { b = flipped(b) }
                }
            }
            Button("Nested nil") {
                withAnimation(.linear(duration: 2)) {
                    a = flipped(a)
                    withAnimation(nil) { b = flipped(b) }
                }
            }
            Button("Empty animation") {
                withAnimation(.linear(duration: 2)) {}
                a = flipped(a)
            }
            Button("Written inside then outside") {
                let target = flipped(a)
                withAnimation(.linear(duration: 2)) { a = 150 }
                a = target
            }
            Button("Written outside then inside") {
                let target = flipped(b)
                b = 150
                withAnimation(.linear(duration: 2)) { b = target }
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
