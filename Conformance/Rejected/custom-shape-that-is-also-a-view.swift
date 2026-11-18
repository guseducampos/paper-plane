import SwiftUI

struct Tick: View, Shape {
    func path(in rect: CGRect) -> Path { Path(rect) }
    var body: some View { Text("a") }
}

struct ContentView: View {
    var body: some View { Text("a") }
}
