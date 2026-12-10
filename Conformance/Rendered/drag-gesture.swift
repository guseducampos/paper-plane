import SwiftUI

struct ContentView: View {
    @State private var offset = 0.0

    var body: some View {
        Circle()
            .frame(width: 40, height: 40)
            .offset(x: offset)
            .gesture(DragGesture().onChanged { value in offset = value.translation.width })
    }
}
