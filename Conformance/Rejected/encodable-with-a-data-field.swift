import SwiftUI

struct Blob: Encodable {
    let payload: Data
}

let data = try? JSONEncoder().encode(Blob(payload: Data("hi".utf8)))
print(data?.count ?? 0)
