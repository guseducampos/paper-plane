import SwiftUI

struct Wave: Shape {
    let amount: Double

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let size = (try? JSONEncoder().encode([amount]))?.count ?? 0
        path.addRect(CGRect(x: 0, y: 0, width: Double(size), height: rect.height))
        return path
    }
}

struct ContentView: View {
    var body: some View {
        Wave(amount: 1).fill(.blue)
    }
}
