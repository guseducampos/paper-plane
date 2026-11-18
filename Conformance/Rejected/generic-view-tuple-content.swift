import SwiftUI

struct Pairing<Content: View>: View {
    let pair: (Content, Content)

    var body: some View { HStack { pair.0; pair.1 } }
}

struct ContentView: View {
    var body: some View { Pairing(pair: (Text("a"), Text("b"))) }
}
