import SwiftUI

struct Inner {
    let value: Int
}

struct Outer: Encodable {
    let inner: Inner
}

print("made")
