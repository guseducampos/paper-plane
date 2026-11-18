import SwiftUI

struct ContentView: View {
    var body: some View {
        GeometryReader { proxy in
            Text("x \(proxy.frame(in: .named("stack")).minX)")
        }
        .coordinateSpace(.named("stack"))
    }
}
