import SwiftUI

enum Load {
    case empty
    case named(String)
}

struct ContentView: View {
    let state = Load.named("a")

    var body: some View {
        switch state {
        case .empty, .named(let name):
            Text(name)
        }
    }
}
