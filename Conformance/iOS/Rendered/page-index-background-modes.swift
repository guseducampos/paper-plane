import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            pages("Automatic").indexViewStyle(.page(backgroundDisplayMode: .automatic))
            pages("Always").indexViewStyle(.page(backgroundDisplayMode: .always))
            pages("Interactive").indexViewStyle(.page(backgroundDisplayMode: .interactive))
            pages("Never").indexViewStyle(.page(backgroundDisplayMode: .never))
        }
    }

    func pages(_ title: String) -> some View {
        TabView {
            Text(title).font(.title2)
            Text("\(title) two").font(.title2)
            Text("\(title) three").font(.title2)
        }
        .tabViewStyle(.page)
        .frame(height: 140)
        .background(Color.teal.opacity(0.2))
    }
}
