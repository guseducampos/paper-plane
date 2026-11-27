import SwiftUI

struct Upload: Encodable {
    let bytes: Data
    let name: String
}

struct Scores: Encodable {
    let byRound: [Int: String]
}

enum Kind: Encodable {
    case small
    case large
}

enum Shape: Encodable {
    case circle(Double)
}

let upload = Upload(bytes: Data("hi".utf8), name: "a")
let scores = Scores(byRound: [1: "one"])
print(upload.name, upload.bytes.count, scores.byRound.count, Kind.small == .small)
switch Shape.circle(2) {
case .circle(let radius):
    print(radius)
}
