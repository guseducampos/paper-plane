import SwiftUI

struct HomeTab: View {
    var body: some View {
        NavigationStack {
            List(1...10, id: \.self) { i in
                Text("Item \(i)")
            }
            .navigationTitle("Home")
        }
    }
}

struct ExploreTab: View {
    @State private var liked = false

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: liked ? "heart.fill" : "heart")
                .font(.system(size: 60))
                .foregroundStyle(.red)
                .onTapGesture { liked.toggle() }
            Text("Tap the heart")
        }
    }
}

struct ContentView: View {
    @State private var selection = 0

    var body: some View {
        TabView(selection: $selection) {
            Tab("Home", systemImage: "house", value: 0) {
                HomeTab()
            }
            Tab("Explore", systemImage: "safari", value: 1) {
                ExploreTab()
            }
            Tab("Account", systemImage: "person", value: 2) {
                Text("Account")
            }
            .badge(3)
        }
    }
}
