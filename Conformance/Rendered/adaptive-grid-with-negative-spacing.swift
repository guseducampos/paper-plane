import SwiftUI

struct ContentView: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 60), spacing: -20)], spacing: 4) {
            ForEach(0..<8, id: \.self) { index in
                Color.blue.opacity(0.2 + Double(index) * 0.1).frame(height: 30)
            }
        }
        .frame(width: 300)
    }
}
