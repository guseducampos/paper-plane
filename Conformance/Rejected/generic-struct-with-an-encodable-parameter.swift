import SwiftUI

struct Box<Value: Encodable> {
    let value: Value
}

print(Box(value: 1).value)
