import SwiftUI

struct ContentView: View {
    @State private var value = ""

    var body: some View {
        TextEditor(text: $value)
    }
}
