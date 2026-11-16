import SwiftUI

struct Point {
    var x: Int
}

struct ContentView: View {
    @State private var point = Point(x: 0)

    var body: some View {
        Button("Move") { point.x += 1 }
            .onChange(of: point) { print("moved") }
    }
}
