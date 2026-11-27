import SwiftUI

func size(_ pretty: Bool) -> Int {
    let encoder = JSONEncoder()
    var total = 0
    if pretty {
        total = (try? encoder.encode([1]))?.count ?? 0
    } else {
        encoder.outputFormatting = .prettyPrinted
    }
    return total
}

print(size(false))
