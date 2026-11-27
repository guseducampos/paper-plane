import SwiftUI

struct Box {
    var size = 0.0 {
        didSet { print("size", size) }
    }
}

struct Frame: Shape {
    func path(in rect: CGRect) -> Path {
        var box = Box()
        box.size = rect.width
        return Path(CGRect(x: 0, y: 0, width: box.size, height: box.size))
    }
}

struct ContentView: View {
    var body: some View {
        Frame().fill(.blue)
    }
}
