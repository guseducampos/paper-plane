import SwiftUI

struct Slot<Content: View>: View {
    enum State {
        case empty
        case filled(Content)
    }

    let state: State

    var body: some View { Text("slot") }
}

struct ContentView: View {
    var body: some View { Slot<Text>(state: .empty) }
}
