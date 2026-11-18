import SwiftUI

func log2<T>(_ value: T) -> T {
    print("generic")
    return value
}

print(log2(8.0))
