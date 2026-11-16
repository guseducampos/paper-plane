import SwiftUI

struct ContentView: View {
    @State private var on = false

    var body: some View {
        if on {
            Text("x")
                .transition(.blurReplace)
        }
    }
}
