import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            card("Generic method") {
                Text("First")
                Text("Second")
            }
            section(title: "Opaque parameter") {
                Image(systemName: "leaf")
            }
            Text("Modified")
                .framed { Color.orange.frame(width: 8, height: 8) }
        }
        .frame(width: 240)
    }

    func card<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading) {
            Text(title).bold()
            content()
        }
        .padding(6)
        .border(Color.gray)
    }

    @ViewBuilder
    func section(title: String, @ViewBuilder content: () -> some View) -> some View {
        HStack {
            content()
            Text(title)
        }
    }
}

extension View {
    func framed<Badge: View>(@ViewBuilder badge: () -> Badge) -> some View {
        HStack {
            badge()
            self
        }
        .padding(4)
        .background(Color.blue.opacity(0.2))
    }
}
