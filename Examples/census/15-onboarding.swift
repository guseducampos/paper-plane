import SwiftUI

struct Page: Identifiable {
    let id = UUID()
    let symbol: String
    let title: String
    let text: String
}

struct ContentView: View {
    @State private var page = 0
    @State private var done = false

    let pages = [
        Page(symbol: "sparkles", title: "Welcome", text: "Discover a new way to work."),
        Page(symbol: "bell.badge", title: "Stay informed", text: "Get notified about what matters."),
        Page(symbol: "person.2", title: "Collaborate", text: "Invite your team in one tap.")
    ]

    var body: some View {
        if done {
            Text("You're all set!").font(.largeTitle)
        } else {
            VStack {
                TabView(selection: $page) {
                    ForEach(Array(pages.enumerated()), id: \.element.id) { index, p in
                        VStack(spacing: 16) {
                            Image(systemName: p.symbol)
                                .font(.system(size: 80))
                                .foregroundStyle(.tint)
                            Text(p.title).font(.title).bold()
                            Text(p.text).multilineTextAlignment(.center)
                        }
                        .padding()
                        .tag(index)
                    }
                }
                .tabViewStyle(.page)
                .indexViewStyle(.page(backgroundDisplayMode: .always))
                Button(page == pages.count - 1 ? "Get started" : "Next") {
                    if page == pages.count - 1 {
                        done = true
                    } else {
                        withAnimation { page += 1 }
                    }
                }
                .buttonStyle(.borderedProminent)
                .padding()
            }
        }
    }
}
