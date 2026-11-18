import SwiftUI

@Observable
class Counter {
    var draws = 0
}

let counter = Counter()

struct Wave: Shape {
    func path(in rect: CGRect) -> Path {
        counter.draws += 1
        return Path(rect)
    }
}

struct ContentView: View {
    var body: some View {
        Wave().fill(.blue).frame(width: 40, height: 40)
    }
}
