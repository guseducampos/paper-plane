import SwiftUI

struct P: Codable {
    let x: Int
}

let pretty = JSONEncoder()
pretty.outputFormatting = .prettyPrinted
let encoders = [JSONEncoder(), pretty]
let sizes = [P(x: 1), P(x: 22)].map { (try? encoders[1].encode($0))?.count ?? 0 }
print(sizes)
let texts = [P(x: 5)].compactMap { try? JSONEncoder().encode($0) }.map { String(decoding: $0, as: UTF8.self) }
print(texts)
