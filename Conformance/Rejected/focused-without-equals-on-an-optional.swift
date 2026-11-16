import SwiftUI

enum Field: Hashable {
    case name
}

struct ContentView: View {
    @FocusState private var field: Field?
    @State private var name = ""

    var body: some View {
        TextField("Name", text: $name)
            .focused($field)
    }
}
