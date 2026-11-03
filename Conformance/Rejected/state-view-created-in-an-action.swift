import SwiftUI

struct Inner: View {
    @State var t = "a"
    var body: some View { Text(t) }
}

struct ContentView: View {
    var body: some View {
        Button("Go") { print(Inner().t) }
    }
}
