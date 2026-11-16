import SwiftUI

struct Point: Equatable {
    var x: Int
    var label: String

    static func == (a: Point, b: Point) -> Bool {
        a.x == b.x
    }
}

enum Mode {
    case light, dark
}

struct ContentView: View {
    @State private var value = 0.0
    @State private var point = Point(x: 0, label: "a")
    @State private var mode: Mode? = nil
    @State private var changes = 0

    var body: some View {
        VStack(spacing: 6) {
            Text("value \(value) point \(point.x) \(point.label) changes \(changes)")
            Button("Negative zero") { value = -0.0 }
            Button("Two") { value = 2 }
            Button("Two again") { value = 2 }
            Button("Relabel") { point.label = "b" }
            Button("Move") { point.x += 1 }
            Button("Dark") { mode = .dark }
        }
        .padding()
        .onChange(of: value, initial: true) { oldValue, newValue in
            changes += 1
            print("value", oldValue, newValue)
        }
        .onChange(of: point) {
            changes += 1
            print("point", point.x, point.label)
        }
        .onChange(of: mode) { oldValue, newValue in
            changes += 1
            print("mode", oldValue == nil, newValue == .dark)
        }
    }
}
