import SwiftUI

struct Tile: Identifiable {
    let id: String
    let score: Int
}

struct ContentView: View {
    let height = 40.0
    let prefix = "Tile"
    private let shelves = (0..<30).map { "Shelf \($0)" }
    private let tiles = (0..<20).map { Tile(id: "T\($0)", score: $0 * 7 % 13) }

    var body: some View {
        ScrollView {
            LazyVStack {
                ForEach(shelves, id: \.self) { shelf in
                    ScrollView(.horizontal) {
                        LazyHStack {
                            ForEach(tiles) { tile in
                                Text("\(prefix) \(shelf) \(tile.id) \(tile.score)")
                            }
                        }
                    }
                    .frame(height: height)
                }
            }
        }
        .frame(width: 300, height: 300)
    }
}
