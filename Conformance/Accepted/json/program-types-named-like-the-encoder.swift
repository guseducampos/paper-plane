import SwiftUI

struct JSONEncoder {
    var outputFormatting = 0

    func encode(_ value: Int) -> String {
        "program \(value) \(outputFormatting)"
    }
}

struct Archive {
    var entries: [String] = []

    mutating func encode(_ text: String) {
        entries.append(text.uppercased())
    }
}

func encode(_ value: Double) -> String {
    "free \(value)"
}

var encoder = JSONEncoder()
encoder.outputFormatting = 3
print(encoder.encode(5))
var archive = Archive()
archive.encode("a")
archive.encode("b")
print(archive.entries)
print(encode(1.5))
