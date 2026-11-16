import SwiftUI

struct Scores: Decodable {
    let byRound: [Int: String]
}

let scores = try? JSONDecoder().decode(Scores.self, from: Data("{}".utf8))
print(scores == nil)
