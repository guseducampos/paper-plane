import SwiftUI

struct ContentView: View {
    var controls: some View {
        Button("x") { }
    }

    var body: some View {
        Button { } label: { controls }
    }
}
