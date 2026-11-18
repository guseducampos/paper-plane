import SwiftUI

struct Badge<Accessory: View>: View {
    let text: String
    let accessory: Accessory

    init(text: String, @ViewBuilder accessory: () -> Accessory = { EmptyView() }) {
        self.text = text
        self.accessory = accessory()
    }

    var body: some View {
        HStack { Text(text); accessory }
            .padding(4)
            .border(Color.gray)
    }
}

struct Tag<Icon: View>: View {
    let title: String
    let icon: Icon

    init(_ title: String, icon: Icon = Image(systemName: "tag")) {
        self.title = title
        self.icon = icon
    }

    var body: some View {
        Label { Text(title) } icon: { icon }
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Badge(text: "Plain")
            Badge(text: "Starred") { Image(systemName: "star.fill") }
            Tag("Default")
            Tag("Custom", icon: Circle().fill(.red).frame(width: 10, height: 10))
        }
        .frame(width: 200)
    }
}
