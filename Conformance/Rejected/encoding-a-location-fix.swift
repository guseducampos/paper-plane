import SwiftUI
import Capabilities

struct Saved: Codable {
    let fix: Location.Fix
}

let fix = try await Location.current()
let data = try JSONEncoder().encode(Saved(fix: fix))
print(data.count)
