import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollView(.horizontal) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 1), spacing: 0)]) {
                ForEach(0..<4, id: \.self) { index in
                    Text("\(index)")
                }
            }
            .frame(width: 1_000_000)
        }
    }
}
