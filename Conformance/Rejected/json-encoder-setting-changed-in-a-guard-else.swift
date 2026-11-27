import SwiftUI

func size(_ ready: Bool) -> Int {
    let made = JSONEncoder()
    guard ready else {
        made.outputFormatting = .prettyPrinted
        return (try? made.encode([1]))?.count ?? 0
    }
    return 0
}

print(size(false))
