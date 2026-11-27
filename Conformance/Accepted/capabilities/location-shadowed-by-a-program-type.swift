import SwiftUI
import Capabilities

struct Location: Identifiable {
    let id: Int
    let name: String

    static func current() -> Location {
        Location(id: 1, name: "Home")
    }
}

let place = Location.current()
print(place.id, place.name)
let places = [place, Location(id: 2, name: "Work")]
print(places.map(\.name))
