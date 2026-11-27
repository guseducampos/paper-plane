import SwiftUI

func size() -> Int {
    var encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    encoder = JSONEncoder()
    return (try? encoder.encode([1]))?.count ?? 0
}

print(size())
