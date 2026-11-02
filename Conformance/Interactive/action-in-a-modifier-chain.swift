import SwiftUI

struct ContentView: View {
    @State private var size = 8.0

    var body: some View {
        Button("Grow") { size += 4 }.padding(size)
    }
}
