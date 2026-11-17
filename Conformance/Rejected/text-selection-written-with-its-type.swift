import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Selectable")
            .textSelection(EnabledTextSelectability.enabled)
    }
}
