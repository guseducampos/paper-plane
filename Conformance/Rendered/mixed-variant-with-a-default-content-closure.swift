import SwiftUI

struct Badge<Extra, Accessory: View>: View {
    let extra: Extra
    let text: String
    let accessory: Accessory

    init(extra: Extra, text: String, @ViewBuilder accessory: () -> Accessory = { EmptyView() }) {
        self.extra = extra
        self.text = text
        self.accessory = accessory()
    }

    var body: some View {
        HStack { Text(text); accessory }
            .padding(4)
            .border(Color.gray)
    }
}

struct Tag<Extra, Icon: View>: View {
    let extra: Extra
    let title: String
    let icon: Icon

    init(extra: Extra, _ title: String, icon: Icon = Image(systemName: "tag")) {
        self.extra = extra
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
            Badge(extra: 0, text: "Plain")
            Badge(extra: 0, text: "Starred") { Image(systemName: "star.fill") }
            Tag(extra: 0, "Default")
            Tag(extra: 0, "Custom", icon: Circle().fill(.red).frame(width: 10, height: 10))
        }
        .frame(width: 200)
    }
}
