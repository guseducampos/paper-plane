import SwiftUI

struct ContentView: View {
    @State private var value = false

    var body: some View {
        DisclosureGroup("More", isExpanded: $value) { Text("Hidden") }
    }
}
