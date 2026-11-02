import SwiftUI

struct ContentView: View {
    @State private var ratio = 1.5
    @State private var name = "**plain**"

    var body: some View {
        VStack {
            Text("ratio \(ratio)")
            Text("**bold** \(name)")
            Button("Change") {
                ratio = ratio * 2
                name = "other"
            }
        }
    }
}
