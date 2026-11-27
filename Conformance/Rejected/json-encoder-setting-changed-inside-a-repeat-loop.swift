import SwiftUI

func size() -> Int {
    let made = JSONEncoder()
    var rounds = 0
    repeat {
        made.outputFormatting = .prettyPrinted
        rounds += 1
    } while rounds < 1
    return (try? made.encode([1]))?.count ?? 0
}

print(size())
