import SwiftUI

struct Pair<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(spacing: 0) {
            content()
            content()
        }
    }
}

struct Twice: ViewModifier {
    func body(content: Content) -> some View {
        Pair { content }
    }
}

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        VStack {
            Button("Tap \(taps)") { taps += 1 }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<200, id: \.self) { number in
                        Text("Row \(number) taps \(taps)").frame(height: 30)
                    }
                }
            }
            .frame(width: 150, height: 200)
            .modifier(Twice())
        }
    }
}
