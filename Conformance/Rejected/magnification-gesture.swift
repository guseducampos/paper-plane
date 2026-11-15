import SwiftUI

struct ContentView: View {
    @State private var scale = 1.0

    var body: some View {
        Image(systemName: "star")
            .scaleEffect(scale)
            .gesture(MagnificationGesture().onChanged { value in scale = value })
    }
}
