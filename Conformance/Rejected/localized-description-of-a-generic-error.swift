import SwiftUI

struct Wrapped<Value>: Error {
    let value: Value
}

do {
    throw Wrapped<Int>(value: 3)
} catch {
    print(error.localizedDescription)
}
