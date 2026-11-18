import SwiftUI

struct Badge<Accessory: View>: View {
    let text: String
    @ViewBuilder let accessory: () -> Accessory

    var body: some View {
        HStack { Text(text); accessory() }
    }
}

extension Badge where Accessory == EmptyView {
    init(text: String) {
        self.init(text: text) { Text("x") }
    }
}

struct ContentView: View {
    var body: some View { Badge(text: "Plain") }
}
