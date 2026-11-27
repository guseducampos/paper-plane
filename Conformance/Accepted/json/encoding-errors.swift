import SwiftUI

struct Sample: Encodable {
    let name: String
    let values: [Double]
    let average: Double?
}

func attempt(_ label: String, _ sample: Sample) {
    do {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = try encoder.encode(sample)
        print(label, "ok", String(decoding: data, as: UTF8.self))
    } catch EncodingError.invalidValue {
        print(label, "invalidValue")
    } catch {
        print(label, "other")
    }
}

attempt("finite", Sample(name: "a", values: [1, 2], average: 1.5))
attempt("nan", Sample(name: "b", values: [Double.nan], average: nil))
attempt("infinity", Sample(name: "c", values: [1], average: Double.infinity))
attempt("negative infinity", Sample(name: "d", values: [-Double.infinity, 2], average: 0))
attempt("computed nan", Sample(name: "e", values: [0.0 / 0.0], average: nil))
attempt("largest", Sample(name: "f", values: [1.7976931348623157e308], average: -1.7976931348623157e308))

do {
    _ = try JSONEncoder().encode([1.0, Double.nan])
    print("encoded nan")
} catch let error as EncodingError {
    print("cast", error.localizedDescription)
} catch {
    print("other")
}

do {
    _ = try JSONEncoder().encode(Double.infinity)
    print("encoded infinity")
} catch is EncodingError {
    print("is EncodingError")
} catch {
    print("other")
}

do {
    _ = try JSONEncoder().encode(["mean": Double.nan])
    print("encoded")
} catch {
    print("general", error.localizedDescription)
}

let skipped = try? JSONEncoder().encode([Double.nan])
print(skipped == nil)
let kept = try? JSONEncoder().encode([1.5])
print(kept?.count ?? -1)

func encodeOrThrow(_ value: Double) throws -> Int {
    let data = try JSONEncoder().encode([value])
    return data.count
}

for value in [1.0, Double.nan, 22.5] {
    do {
        print(try encodeOrThrow(value))
    } catch {
        print("rethrown", error is EncodingError)
    }
}
