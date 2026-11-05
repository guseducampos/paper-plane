import SwiftUI

struct ContentView: View {
    @State private var name: String? = nil

    var body: some View {
        TextField("Name", text: $name)
    }
}
