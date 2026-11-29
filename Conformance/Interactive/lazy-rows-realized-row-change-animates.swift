import SwiftUI

struct ContentView: View {
    @State private var selected = -1

    var body: some View {
        VStack(spacing: 0) {
            Button("Select") {
                withAnimation(.linear(duration: 2)) { selected = 2 }
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(0..<50, id: \.self) { number in
                        Text("Row \(number)")
                            .frame(width: number == selected ? 260 : 100, height: 30)
                            .background(Color.mint)
                    }
                }
            }
        }
        .frame(width: 300, height: 240)
    }
}
