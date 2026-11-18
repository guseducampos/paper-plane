import SwiftUI

@Observable
class Counter {
    var draws = 0
}

enum Store {
    static let counter = Counter()
}

struct Wave: Shape {
    func path(in rect: CGRect) -> Path {
        Store.counter.draws += 1
        return Path(CGRect(x: 0, y: 0, width: Double(Store.counter.draws), height: rect.height))
    }
}

struct ContentView: View {
    var body: some View {
        Wave().fill(.blue).frame(width: 40, height: 40)
    }
}
