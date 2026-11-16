import SwiftUI

struct ContentView: View {
    @FocusState private var isFocused: Bool
    @State private var name = ""

    var body: some View {
        TextField("Name", text: $name)
            .focused($isFocused, equals: true)
    }
}
