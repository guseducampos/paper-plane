import SwiftUI

struct Mirror: View {
    @State private var local = false
    @Binding var shown: Bool

    init(shown: Binding<Bool>) {
        _shown = shown
        print($local.wrappedValue)
    }

    var body: some View {
        Toggle("Mirror", isOn: $shown)
    }
}

struct ContentView: View {
    @State private var flag = false

    var body: some View {
        Mirror(shown: $flag)
    }
}
