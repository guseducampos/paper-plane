import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Text("First page")
                .tabItem {
                    Label("First", systemImage: "1.circle")
                }
            VStack {
                Text("Second page")
                Image(systemName: "star")
            }
            .tabItem {
                Label("Second", systemImage: "2.circle")
            }
        }
        .frame(width: 320, height: 200)
    }
}
