import SwiftUI

struct Panel<Extra, Content: View>: View {
    let extra: Extra
    let title: String
    let content: Content

    init(extra: Extra, title: String, @ViewBuilder content: () -> Content) {
        self.extra = extra
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 4) {
            Text(title).bold()
            content
                .padding(8)
                .background(Color.mint.opacity(0.3))
        }
    }
}

struct Escaping<Extra, Content: View>: View {
    let extra: Extra
    let content: () -> Content

    init(extra: Extra, @ViewBuilder content: @escaping () -> Content) {
        self.extra = extra
        self.content = content
    }

    var body: some View {
        content().border(Color.blue)
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 10) {
            Panel(extra: 0, title: "Stored") {
                Text("Built once")
            }
            Escaping(extra: 0) {
                Text("Escaping closure")
            }
            Panel(extra: 0, title: "Value", content: { Circle().fill(.orange).frame(width: 20, height: 20) })
        }
        .frame(width: 220)
    }
}
