import SwiftUI

struct Badge<Accessory: View>: View {
    let text: String
    @ViewBuilder let accessory: () -> Accessory

    var body: some View {
        HStack(spacing: 4) {
            Text(text)
            accessory()
        }
        .padding(6)
        .background(Capsule().fill(Color.teal.opacity(0.3)))
    }
}

extension Badge where Accessory == EmptyView {
    init(text: String) {
        self.init(text: text) { EmptyView() }
    }
}

struct ContentView: View {
    var body: some View {
        VStack {
            Badge(text: "Plain")
            Badge(text: "New") { Image(systemName: "sparkles") }
        }
        .frame(width: 160)
    }
}
