import SwiftUI

enum AppError: Error {
    case empty
    case tooLong(Int)
    case decoding
}

struct FieldError: Error {
    let field: String
    let code: Int
}

struct Item: Decodable {
    let name: String
}

func validate(_ text: String) throws -> String {
    if text.isEmpty { throw AppError.empty }
    if text.count > 5 { throw AppError.tooLong(text.count) }
    if text == "x" { throw FieldError(field: "name", code: 3) }
    return text
}

func decodeName(_ json: String) throws -> String {
    do {
        return try JSONDecoder().decode(Item.self, from: Data(json.utf8)).name
    } catch {
        throw AppError.decoding
    }
}

func checked(_ text: String) throws -> String {
    do {
        return try validate(text)
    } catch {
        throw error
    }
}

@MainActor
func fetch() async throws -> Int {
    let (data, _) = try await URLSession.shared.data(from: URL(string: "https://example.com")!)
    return data.count
}

for text in ["", "abcdefgh", "x", "ok"] {
    do {
        print(try validate(text))
    } catch {
        print(error)
        print("Failed: \(error)")
        print(String(describing: error))
    }
}

for json in ["{\"name\":\"a\"}", "{}"] {
    do {
        print(try decodeName(json))
    } catch {
        print("decode: \(error)")
    }
}

for text in ["", "ok", "x"] {
    do {
        print(try checked(text))
    } catch {
        print("checked: \(error)")
    }
}

for json in ["{}", "[1]", "{\"name\":\"b\"}"] {
    do {
        let item = try JSONDecoder().decode(Item.self, from: Data(json.utf8))
        print(try validate(item.name))
    } catch let failure as DecodingError {
        print("decoding failed:", failure.localizedDescription)
    } catch {
        print("other: \(error)")
    }
}

for json in ["{}", "{\"name\":\"\"}"] {
    do {
        let item = try JSONDecoder().decode(Item.self, from: Data(json.utf8))
        print(try validate(item.name))
    } catch is DecodingError {
        print("not decoded")
    } catch {
        print(error)
    }
}

do {
    try validate("")
} catch {
    do {
        throw error
    } catch {
        print("again: \(error)")
    }
}

@MainActor
func both(_ step: Int) async throws -> String {
    if step == 0 {
        try Task.checkCancellation()
    }
    return try validate(step == 1 ? "" : "fine")
}

for step in 0...2 {
    do {
        print(try await both(step))
    } catch {
        print("async: \(error)")
    }
}

let mapped = ["", "fine", "x"].map { text -> String in
    do {
        return try validate(text)
    } catch {
        return "mapped: \(error)"
    }
}
print(mapped)
let sorted = ["b", "", "a"].sorted { left, right in
    do {
        let first = try validate(left)
        let second = try validate(right)
        return first < second
    } catch {
        return "\(error)".isEmpty
    }
}
print(sorted.count)
