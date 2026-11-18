import SwiftUI

struct Badge<Accessory: View>: View {
    let text: String
    let accessory: Accessory = EmptyView()

    var body: some View { HStack { Text(text); accessory } }
}

struct ContentView: View {
    var body: some View { Badge<EmptyView>(text: "a") }
}
