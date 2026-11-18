import SwiftUI

struct Panel<Content: View>: View {
    let title: String
    let content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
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

struct Escaping<Content: View>: View {
    let content: () -> Content

    init(@ViewBuilder content: @escaping () -> Content) {
        self.content = content
    }

    var body: some View {
        content().border(Color.blue)
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 10) {
            Panel(title: "Stored") {
                Text("Built once")
            }
            Escaping {
                Text("Escaping closure")
            }
            Panel(title: "Value", content: { Circle().fill(.orange).frame(width: 20, height: 20) })
        }
        .frame(width: 220)
    }
}
