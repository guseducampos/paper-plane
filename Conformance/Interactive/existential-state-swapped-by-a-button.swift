import SwiftUI

protocol Named {
    var name: String { get }
    mutating func grow()
}

struct Person: Named {
    var name: String

    mutating func grow() {
        name += "!"
    }
}

struct Robot: Named {
    var serial: Int
    var name: String { "robot \(serial)" }

    mutating func grow() {
        serial += 1
    }
}

struct ContentView: View {
    @State private var current: any Named = Person(name: "ann")

    var body: some View {
        VStack {
            Text(current.name)
            Button("Grow") {
                current.grow()
                print(current.name)
            }
            Button("Swap") {
                current = current is Person ? Robot(serial: 1) : Person(name: "bo")
                print(current.name)
            }
        }
        .padding()
    }
}
