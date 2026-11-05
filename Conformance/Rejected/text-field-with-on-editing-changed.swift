import SwiftUI

struct ContentView: View {
    @State private var value = ""

    var body: some View {
        TextField("Name", text: $value, onEditingChanged: { _ in })
    }
}
