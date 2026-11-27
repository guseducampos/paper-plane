import SwiftUI

func keep(_ encoder: JSONEncoder) -> Int {
    (try? encoder.encode([1]))?.count ?? 0
}

func size() -> Int {
    let encoder = JSONEncoder()
    let before = keep(encoder)
    encoder.outputFormatting = .prettyPrinted
    return before
}

print(size())
