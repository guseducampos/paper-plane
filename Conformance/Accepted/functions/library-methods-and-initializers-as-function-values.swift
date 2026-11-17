import SwiftUI

let words = ["1", "x", "42"]
print(words.compactMap(Int.init))
print([1, 2, 3].map(String.init))
print([3.7, -1.2].map(Int.init))
let link: String? = "https://example.com/a"
print(link.flatMap(URL.init(string:))?.absoluteString ?? "none")
let missing: String? = nil
print(missing.flatMap(URL.init(string:))?.absoluteString ?? "none")
let date: Date? = Date(timeIntervalSince1970: 1_700_000_000)
print(date.map(Calendar.current.isDateInToday) ?? true)
let dates = [Date(timeIntervalSince1970: 0), Date(timeIntervalSince1970: 1_700_000_000)]
print(dates.filter(Calendar.current.isDateInToday).count)
