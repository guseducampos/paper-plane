import SwiftUI

struct Point {
    var x = 0
}

struct ContentView: View {
    @State private var point = Point()

    var body: some View {
        Text("x")
            .animation(.default, value: point)
    }
}
