import SwiftUI

func size() -> Int {
    let made = JSONEncoder()
    do {
        return try made.encode([Double.nan]).count
    } catch {
        made.outputFormatting = .prettyPrinted
        return -1
    }
}

print(size())
