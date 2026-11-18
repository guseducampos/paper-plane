import SwiftUI

struct ContentView: View {
    @State private var presses = 0

    var body: some View {
        VStack {
            Text("a").onAppear { print("before") }
            GeometryReader { _ in
                Text("b").onAppear { print("inside") }
            }
            .frame(height: 20)
            Text("c").onAppear { print("after") }
            Button("Pressed \(presses)") {
                presses += 1
                print("pressed")
            }
        }
        .frame(width: 200, height: 120)
    }
}
