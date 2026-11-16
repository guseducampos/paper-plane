import SwiftUI

struct Item: Decodable {
    let id: Int
    let name: String
}

enum Kind: String, Decodable {
    case a, b
}

struct Tagged: Decodable {
    let kind: Kind
}

func attempt(_ label: String, _ text: String) {
    do {
        let item = try JSONDecoder().decode(Item.self, from: Data(text.utf8))
        print(label, "ok", item.id, item.name)
    } catch DecodingError.keyNotFound {
        print(label, "keyNotFound")
    } catch DecodingError.typeMismatch {
        print(label, "typeMismatch")
    } catch DecodingError.valueNotFound {
        print(label, "valueNotFound")
    } catch DecodingError.dataCorrupted {
        print(label, "dataCorrupted")
    } catch {
        print(label, "other")
    }
}

attempt("valid", "{\"id\": 1, \"name\": \"a\"}")
attempt("whole double", "{\"id\": 1.0, \"name\": \"a\"}")
attempt("fraction", "{\"id\": 1.5, \"name\": \"a\"}")
attempt("string number", "{\"id\": \"1\", \"name\": \"a\"}")
attempt("missing", "{\"id\": 1}")
attempt("null", "{\"id\": 1, \"name\": null}")
attempt("too big", "{\"id\": 1e30, \"name\": \"a\"}")
attempt("int max", "{\"id\": 9223372036854775807, \"name\": \"a\"}")
attempt("past int max", "{\"id\": 9223372036854775808, \"name\": \"a\"}")
attempt("bool for int", "{\"id\": true, \"name\": \"a\"}")
attempt("not json", "{\"id\": 1, ")
attempt("empty", "")
attempt("array", "[]")
attempt("first error wins", "{\"name\": 5}")
attempt("duplicate", "{\"id\": 1, \"id\": 2, \"name\": \"a\"}")

do {
    _ = try JSONDecoder().decode(Tagged.self, from: Data("{\"kind\": \"c\"}".utf8))
    print("kind ok")
} catch is DecodingError {
    print("kind is DecodingError")
} catch {
    print("kind other")
}

let result = try? JSONDecoder().decode([Int].self, from: Data("[1, \"x\"]".utf8))
print(result == nil)
