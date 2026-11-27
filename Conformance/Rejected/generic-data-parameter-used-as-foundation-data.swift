import SwiftUI

struct Holder<Data> {
    let value: Data

    func size() -> Int {
        Data("abc".utf8).count
    }
}

print(Holder<Int>(value: 1).size())
