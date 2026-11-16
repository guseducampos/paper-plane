import SwiftUI

struct ContentView: View {
    @State private var size = 0
    let title = Text("Size")
    var body: some View {
        Picker(title, selection: $size) {
            Text("Small").tag(0)
            Text("Large").tag(1)
        }
    }
}
