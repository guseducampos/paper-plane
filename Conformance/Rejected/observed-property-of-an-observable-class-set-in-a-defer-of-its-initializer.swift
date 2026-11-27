import SwiftUI

@Observable
final class Tracked {
    var name = "" {
        willSet { print("tracked will", newValue) }
    }
    init(name: String) {
        defer { self.name = name }
        print("tracked init")
    }
}

print(Tracked(name: "b").name)
