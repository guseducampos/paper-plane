import SwiftUI

func check() throws {
    throw EncodingError.invalidValue(1, EncodingError.Context(codingPath: [], debugDescription: "bad"))
}

do {
    try check()
} catch {
    print("caught")
}
