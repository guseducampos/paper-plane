import SwiftUI

struct Row: View {
    let number: Int
    let limits = [10, 20, 30]

    var body: some View {
        Text("Row \(number) limit \(number < 4990 ? limits[number % 3] : limits[number])")
            .frame(height: 30)
    }
}

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<5000, id: \.self) { number in
                    Row(number: number)
                }
            }
        }
        .frame(width: 300, height: 200)
    }
}
