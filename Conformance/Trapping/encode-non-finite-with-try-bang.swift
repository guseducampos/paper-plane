import SwiftUI

struct Stat: Encodable {
    let value: Double
}

let finite = try! JSONEncoder().encode(Stat(value: 1))
print(finite.count)
let broken = try! JSONEncoder().encode(Stat(value: Double.nan))
print(broken.count)
