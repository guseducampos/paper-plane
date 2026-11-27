import SwiftUI

func size() -> Int {
    let made = JSONEncoder()
    let configure = { made.outputFormatting = .prettyPrinted }
    let first = (try? made.encode([1]))?.count ?? 0
    configure()
    return first
}

print(size())
