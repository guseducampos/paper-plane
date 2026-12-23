import Capabilities
import SwiftUI

struct Status: Decodable {
    let gate: String
}

func gate(_ data: Data) throws -> String {
    try JSONDecoder().decode(Status.self, from: data).gate
}

do {
    print("read", try gate(try await HostData.read("status")))
    print("next", try gate(try await HostData.next("status")))
    print("read again", try gate(try await HostData.read("status")))
    print("next again", try gate(try await HostData.next("status")))
    print("first next", String(decoding: try await HostData.next("note"), as: UTF8.self))
    print("note", try await HostData.text("note"))
} catch {
    print("failed", error.localizedDescription)
}

do {
    let missing = try await HostData.next("missing")
    print("unexpected", missing.count)
} catch HostData.Failure.unavailable {
    print("missing is unavailable")
} catch {
    print("other")
}
