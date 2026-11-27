import SwiftUI

protocol Polygon {
    var sides: Int { get }
}

struct Square: Polygon, Encodable {
    let sides = 4
}

let shape: any Polygon = Square()
let data = try? JSONEncoder().encode(shape)
print(data?.count ?? 0)
