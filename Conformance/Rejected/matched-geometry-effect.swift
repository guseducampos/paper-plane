import SwiftUI

struct ContentView: View {
    @Namespace private var space
    @State private var on = false

    var body: some View {
        Text("x")
            .matchedGeometryEffect(id: "x", in: space)
    }
}
