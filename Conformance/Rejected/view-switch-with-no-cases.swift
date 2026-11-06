import SwiftUI

enum Empty {}

struct Child: View {
    let value: Empty

    var body: some View {
        switch value {}
    }
}

struct ContentView: View {
    var body: some View {
        Text("a")
    }
}
