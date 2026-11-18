import SwiftUI

struct ContentView: View {
    let colors: [Color] = [.red, .orange, .yellow, .green, .mint, .teal, .cyan, .blue, .indigo, .purple]
    let columns = [GridItem(.adaptive(minimum: 50, maximum: 70), spacing: 6)]

    var body: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 60))]) {
                ForEach(0..<10) { index in
                    RoundedRectangle(cornerRadius: 6).fill(colors[index]).frame(height: 30)
                }
            }
            .frame(width: 280)
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(0..<7) { index in
                    Text("\(index)").frame(maxWidth: .infinity).padding(4).background(.yellow)
                }
            }
            .frame(width: 200)
            LazyHGrid(rows: [GridItem(.adaptive(minimum: 20)), GridItem(.fixed(30))]) {
                ForEach(0..<8) { index in
                    Text("r\(index)").background(.mint)
                }
            }
            .frame(height: 100)
        }
        .padding()
    }
}
