import SwiftUI

func log(_ value: Double) -> Double {
    print(value)
    return value
}

struct Bar: Shape {
    func path(in rect: CGRect) -> Path { Path(CGRect(x: 0, y: 0, width: log(rect.width), height: 4)) }
}

struct ContentView: View {
    var body: some View {
        Bar().fill(.red)
    }
}
