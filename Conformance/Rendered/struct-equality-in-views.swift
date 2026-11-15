import SwiftUI

struct Point: Equatable {
    var x: Int
    var y: Int
}

enum Filter: Hashable {
    case all
    case tag(String)
}

struct Badge: View {
    let filter: Filter
    let current: Filter

    var body: some View {
        if filter == current {
            Text("current")
        } else {
            Text("other")
        }
    }
}

struct ContentView: View {
    let origin = Point(x: 0, y: 0)
    let points = [Point(x: 0, y: 0), Point(x: 1, y: 2)]
    let filters: [Filter] = [.all, .tag("a")]

    var body: some View {
        VStack {
            ForEach(points.indices, id: \.self) { index in
                if points[index] == origin {
                    Text("origin")
                } else {
                    Text("point \(index)")
                }
            }
            Text("\(points.contains(Point(x: 1, y: 2))) \(points.firstIndex(of: origin) ?? -1)")
            ForEach(filters.indices, id: \.self) { index in
                Badge(filter: filters[index], current: .tag("a"))
            }
            Text("\(filters.filter { $0 != .all }.count)")
        }
        .padding()
    }
}
