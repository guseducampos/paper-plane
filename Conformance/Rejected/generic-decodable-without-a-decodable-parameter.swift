import SwiftUI

struct Box<T>: Decodable {
    let value: T
}

let data = Data("{\"value\": 1}".utf8)
do {
    let box = try JSONDecoder().decode(Box<Int>.self, from: data)
    print(box.value)
} catch {
    print("failed")
}
