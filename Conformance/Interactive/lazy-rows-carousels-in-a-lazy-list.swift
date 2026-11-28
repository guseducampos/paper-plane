import SwiftUI

struct Tile: View {
    let shelf: Int
    let number: Int
    @State private var picked = false

    var body: some View {
        Text("\(shelf).\(number)")
            .frame(width: 60, height: 40)
            .background(picked ? Color.orange : Color.gray.opacity(0.2))
            .onTapGesture { picked.toggle() }
    }
}

struct Shelf: View {
    let shelf: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Shelf \(shelf)")
            ScrollView(.horizontal) {
                LazyHStack(spacing: 4) {
                    ForEach(0..<200, id: \.self) { number in
                        Tile(shelf: shelf, number: number)
                    }
                }
            }
        }
        .frame(height: 70)
    }
}

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<1000, id: \.self) { shelf in
                    Shelf(shelf: shelf)
                }
            }
        }
        .frame(width: 300, height: 220)
    }
}
