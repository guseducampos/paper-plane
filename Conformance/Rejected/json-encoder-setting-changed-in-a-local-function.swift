import SwiftUI

func size() -> Int {
    let made = JSONEncoder()
    func configure() {
        made.outputFormatting = .prettyPrinted
    }
    configure()
    return (try? made.encode([1]))?.count ?? 0
}

print(size())
