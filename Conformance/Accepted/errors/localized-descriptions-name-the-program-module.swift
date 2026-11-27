import SwiftUI

enum Plain: Error {
    case first, second, third
}

enum Mixed: Error {
    case idle
    case status(Int)
    case missing
    case named(String)
    case last
}

enum Numbered: Int, Error {
    case low = -3
    case zero = 0
    case high = 41
    case next
}

enum Spelled: String, Error {
    case first = "uno"
    case second = "dos"
}

struct Failure: Error {
    let code: Int
}

struct Empty: Error {}

struct Unconformed: Error {
    var errorDescription: String? { "ignored" }
}

enum Holder {
    enum Inner: Error {
        case only
    }
}

enum Partly: LocalizedError {
    case known, unknown

    var errorDescription: String? {
        self == .known ? "Known." : nil
    }
}

enum Silent: LocalizedError {
    case quiet
}

enum Suggesting: LocalizedError {
    case retry

    var recoverySuggestion: String? { "Try again." }
}

func fail(_ step: Int) throws {
    switch step {
    case 0: throw Plain.first
    case 1: throw Plain.third
    case 2: throw Mixed.idle
    case 3: throw Mixed.status(500)
    case 4: throw Mixed.missing
    case 5: throw Mixed.named("a")
    case 6: throw Mixed.last
    case 7: throw Numbered.low
    case 8: throw Numbered.zero
    case 9: throw Numbered.next
    case 10: throw Spelled.second
    case 11: throw Failure(code: 9)
    case 12: throw Empty()
    case 13: throw Unconformed()
    case 14: throw Holder.Inner.only
    case 16: throw Partly.known
    case 17: throw Partly.unknown
    case 18: throw Silent.quiet
    case 19: throw Suggesting.retry
    case 20: throw CancellationError()
    case 21: throw URLError(.badURL)
    default: break
    }
}

for step in 0...22 {
    do {
        try fail(step)
        print("no error")
    } catch {
        print(error.localizedDescription)
    }
}

print(Plain.second.localizedDescription)
print(Mixed.status(1).localizedDescription)
print(Numbered.high.localizedDescription)
print(Failure(code: 2).localizedDescription)
let message = "Failed: \(Holder.Inner.only.localizedDescription)"
print(message)
