import SwiftUI

struct ContentView: View {
    let colors: [Color] = [.red, .orange, .yellow, .green, .blue, .purple]

    var body: some View {
        GeometryReader { proxy in
            let columns = max(Int(proxy.size.width / 44), 1)
            let side = proxy.size.width / Double(columns)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(0..<3) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<columns, id: \.self) { column in
                            colors[(row * columns + column) % colors.count]
                                .frame(width: side, height: side / 2)
                        }
                    }
                }
            }
            Text("\(columns) columns of \(Int(side))")
                .offset(y: side * 1.5 + 4)
        }
        .frame(width: 230, height: 140)
        .padding()
    }
}
