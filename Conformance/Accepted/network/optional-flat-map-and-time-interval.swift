import SwiftUI

func positive(_ value: Int) -> Int? {
    value > 0 ? value : nil
}

let present: Int? = 4
let absent: Int? = nil
let negative: Int? = -3
print(present.flatMap(positive) ?? 0, absent.flatMap(positive) ?? 0, negative.flatMap(positive) ?? 0)
print(present.flatMap { $0 > 2 ? "big \($0)" : nil } ?? "none")
let address: String? = "https://example.com/a"
let url = address.flatMap { URL(string: $0) }
print(url?.absoluteString ?? "none")
let seconds = 1_700_000_000
let interval = TimeInterval(seconds)
print(interval, TimeInterval(2.5) * 2)
print(Date(timeIntervalSince1970: TimeInterval(seconds)).timeIntervalSince1970)
