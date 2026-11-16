import SwiftUI

struct ContentView: View {
    @State private var isFocused = false
    @State private var name = ""

    var body: some View {
        TextField("Name", text: $name)
            .focused($isFocused)
    }
}
