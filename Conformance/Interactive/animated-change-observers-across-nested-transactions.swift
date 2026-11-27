import SwiftUI

struct ContentView: View {
    @State private var a = 0

    var body: some View {
        VStack {
            Text("a \(a)")
                .onChange(of: a) { old, new in print("a changed", old, new) }
            Button("Three separate") {
                withAnimation(.linear(duration: 0.2)) { a += 1 }
                withAnimation(.easeIn(duration: 0.2)) { a += 1 }
                withAnimation(.linear(duration: 0.2)) { a += 1 }
            }
            Button("Nested two") {
                withAnimation(.linear(duration: 0.2)) {
                    a += 1
                    withAnimation(.easeIn(duration: 0.2)) { a += 1 }
                }
            }
            Button("Nested then plain") {
                withAnimation(.linear(duration: 0.2)) {
                    a += 1
                    withAnimation(.easeIn(duration: 0.2)) { a += 1 }
                }
                a += 1
            }
            Button("Nested three") {
                withAnimation(.linear(duration: 0.2)) {
                    a += 1
                    withAnimation(.easeIn(duration: 0.2)) { a += 1 }
                    a += 1
                }
            }
            Button("Inner then outer") {
                withAnimation(.linear(duration: 0.2)) {
                    withAnimation(.easeIn(duration: 0.2)) { a += 1 }
                    a += 1
                }
            }
            Button("Four alternating") {
                a += 1
                withAnimation(.linear(duration: 0.2)) { a += 1 }
                a += 1
                withAnimation(.linear(duration: 0.2)) { a += 1 }
            }
            Button("Plain, plain-nil, plain") {
                a += 1
                withAnimation(nil) { a += 1 }
                a += 1
            }
        }
        .padding()
    }
}
