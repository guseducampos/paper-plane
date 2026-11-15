import SwiftUI

struct ContentView: View {
    let columns = [GridItem(.flexible()), GridItem(.flexible())]
    let rows: [GridItem] = Array(repeating: GridItem(.fixed(20), spacing: 4), count: 3)
    let colors: [Color] = [.red, .orange, .yellow, .green, .blue, .purple]

    var body: some View {
        VStack(spacing: 12) {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(0..<6) { index in
                    colors[index].frame(height: 20)
                }
            }
            .frame(width: 200)
            LazyVGrid(columns: [GridItem(.fixed(40)), GridItem(.fixed(40))], alignment: .leading) {
                ForEach(colors.indices, id: \.self) { index in
                    Text("\(index)").frame(width: 30, height: 20).background(colors[index])
                }
            }
            .frame(width: 200)
            LazyVGrid(columns: [GridItem(.fixed(50)), GridItem(.flexible(), spacing: 2), GridItem(.flexible(minimum: 20, maximum: 60), alignment: .trailing)]) {
                Text("a")
                Text("b")
                Text("c")
            }
            .frame(width: 200)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 4) {
                ForEach(0..<6) { index in
                    Circle().fill(colors[index]).frame(height: 16)
                }
            }
            .frame(width: 200)
            LazyHGrid(rows: rows, spacing: 6) {
                ForEach(0..<6) { index in
                    Rectangle().fill(colors[index]).frame(width: 20)
                }
            }
            .frame(height: 80)
            LazyHGrid(rows: [GridItem()]) {
                Text("one row")
            }
        }
        .padding()
    }
}
