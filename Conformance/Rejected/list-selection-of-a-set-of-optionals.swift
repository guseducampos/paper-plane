import SwiftUI

struct ContentView: View {
    @State private var selected: Set<Int?> = []
    var body: some View {
        List(selection: $selected) {
            Text("One").tag(1)
        }
    }
}
