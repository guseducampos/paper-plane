import SwiftUI

struct Upload: Encodable {
    let name: String
    let size: Int
    let cached: Bool
    let kind = "file"
    var retries = 2
    var summary: String {
        "\(name) \(size)"
    }

    enum CodingKeys: String, CodingKey {
        case name
        case size = "byte_count"
        case kind
        case retries
    }
}

struct Envelope: Encodable {
    let id: UUID
    let uploads: [Upload]
    let meta: [String: [Int]]
    let next: Envelope2?
}

struct Envelope2: Encodable {
    let page: Int
}

struct Score {
    let value: Int
    let label: String?
}

extension Score: Encodable {}

let encoder = JSONEncoder()
encoder.outputFormatting = .sortedKeys
do {
    var upload = Upload(name: "a.txt", size: 10, cached: true)
    upload.retries = 5
    print(String(decoding: try encoder.encode(upload), as: UTF8.self), upload.summary)
    let envelope = Envelope(
        id: UUID(uuidString: "A0000000-0000-0000-0000-00000000000B")!,
        uploads: [upload, Upload(name: "b", size: 0, cached: false)],
        meta: ["sizes": [10, 0], "none": []],
        next: Envelope2(page: 2)
    )
    print(String(decoding: try encoder.encode(envelope), as: UTF8.self))
    print(String(decoding: try encoder.encode([Score(value: 3, label: nil), Score(value: 4, label: "four")]), as: UTF8.self))
} catch {
    print("failed")
}
