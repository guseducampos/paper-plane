import SwiftUI

struct ContentView: View {
    @State private var a = 0
    @State private var b = 0

    var body: some View {
        VStack {
            Text("a \(a) b \(b)")
                .onChange(of: a) { old, new in print("a changed", old, new) }
                .onChange(of: b) { old, new in print("b changed", old, new) }
            Button("Plain twice") {
                a += 1
                a += 1
            }
            Button("Animated then plain") {
                withAnimation(.linear(duration: 0.2)) { a += 1 }
                a += 1
            }
            Button("Plain then animated") {
                a += 1
                withAnimation(.linear(duration: 0.2)) { a += 1 }
            }
            Button("Same animation twice") {
                withAnimation(.linear(duration: 0.2)) { a += 1 }
                withAnimation(.linear(duration: 0.2)) { a += 1 }
            }
            Button("Nested") {
                withAnimation(.linear(duration: 0.2)) {
                    a += 1
                    withAnimation(.easeIn(duration: 0.2)) { a += 1 }
                    a += 1
                }
            }
            Button("Nil inside plain") {
                a += 1
                withAnimation(nil) { a += 1 }
            }
            Button("Two values") {
                withAnimation(.linear(duration: 0.2)) { a += 1 }
                b += 1
                withAnimation(.linear(duration: 0.2)) { a += 1 }
            }
            Button("Empty animation between") {
                a += 1
                withAnimation(.linear(duration: 0.2)) {}
                a += 1
            }
            Button("Default animations") {
                withAnimation { a += 1 }
                withAnimation { a += 1 }
            }
        }
        .padding()
    }
}
