import SwiftUI

struct Pair<Leading: View, Trailing: View>: View {
    let leading: Leading
    let trailing: Trailing

    init(leading: Leading, trailing: Leading) {
        self.leading = leading
        self.trailing = trailing
    }

    var body: some View { HStack { leading; trailing } }
}

struct ContentView: View {
    var body: some View { Pair(leading: Text("a"), trailing: Text("b")) }
}
