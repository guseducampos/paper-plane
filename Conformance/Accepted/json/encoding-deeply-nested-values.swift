import SwiftUI

struct Node: Codable {
    let children: [Node]
}

func chain(_ depth: Int) -> Node {
    var node = Node(children: [])
    for _ in 0..<depth {
        node = Node(children: [node])
    }
    return node
}

func encoded(_ node: Node, wraps: Int) throws -> Data {
    switch wraps {
    case 0: return try JSONEncoder().encode(node)
    case 1: return try JSONEncoder().encode([node])
    default: return try JSONEncoder().encode([[node]])
    }
}

func attempt(_ label: String, _ node: Node, wraps: Int) {
    do {
        let data = try encoded(node, wraps: wraps)
        print(label, "ok", data.count)
    } catch EncodingError.invalidValue {
        print(label, "invalidValue")
    } catch {
        print(label, "other")
    }
}

for depth in [10, 250, 254, 255, 256, 300, 400, 510] {
    let node = chain(depth)
    attempt("node \(depth)", node, wraps: 0)
    attempt("wrapped \(depth)", node, wraps: 1)
    attempt("twice \(depth)", node, wraps: 2)
}

let roundTrip = try? JSONDecoder().decode(Node.self, from: JSONEncoder().encode(chain(200)))
print(roundTrip?.children.count ?? -1)
