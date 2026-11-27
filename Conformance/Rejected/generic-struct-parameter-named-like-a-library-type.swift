import SwiftUI

struct Box<Date> {
    let tag: Date
    var seconds: Double { Date(timeIntervalSince1970: 5).timeIntervalSince1970 }
}

print(Box<Int>(tag: 1).seconds)
