import SwiftUI

struct ContentView: View {
    @State private var color = Color.red

    var body: some View {
        Path { path in path.addEllipse(in: .zero) }
    }
}
