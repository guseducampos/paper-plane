import SwiftUI

func fail(_ step: Int) throws {
    if step == 0 { throw URLError(.timedOut) }
    if step == 1 { throw CancellationError() }
}

func decode() throws -> Int {
    return try JSONDecoder().decode([Int].self, from: Data("[1, 2]".utf8)).count
}

for step in 0...2 {
    do {
        try fail(step)
        print(try decode())
    } catch {
        print(error.localizedDescription)
    }
}
