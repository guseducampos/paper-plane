import SwiftUI

struct Shelf {
    struct UUID {
        let uuidString = "own uuid"
    }

    struct IndexSet {
        let count = 42
    }

    struct URL {
        let host = "own host"
    }

    struct CGPoint {
        let x = 7
    }

    struct Set {
        let isEmpty = "own set"
    }

    struct Binding {
        let wrappedValue = "own binding"
    }

    struct Color {
        let name = "own color"
    }

    struct TimeZone {
        let identifier = "own zone"
    }

    func show() {
        print(UUID().uuidString)
        print(IndexSet().count)
        print(URL().host)
        print(CGPoint().x)
        print(Set().isEmpty)
        print(Binding().wrappedValue)
        print(Color().name)
        print(TimeZone().identifier)
    }
}

Shelf().show()
