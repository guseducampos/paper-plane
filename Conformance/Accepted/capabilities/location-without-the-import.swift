import SwiftUI

struct Location: Identifiable, Equatable {
    let id: Int
    let latitude: Double

    struct Fix {
        let value: Int
    }
}

let fix = Location.Fix(value: 3)
print(fix.value)
let here = Location(id: 1, latitude: 2.5)
print(here == Location(id: 1, latitude: 2.5), here.latitude)
