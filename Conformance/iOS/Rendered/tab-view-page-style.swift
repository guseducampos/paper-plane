import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Text("First page").font(.largeTitle)
            Text("Second page").font(.largeTitle)
        }
        .tabViewStyle(.page)
        .background(Color.teal.opacity(0.3))
    }
}
