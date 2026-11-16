import SwiftUI

struct ContentView: View {
    @State private var selection = Set<Int>()

    var body: some View {
        List(selection: $selection) {
            Text("One").tag(1)
        }
    }
}
