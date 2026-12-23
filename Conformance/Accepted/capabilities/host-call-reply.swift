import Capabilities
import SwiftUI

struct Search: Encodable {
    let origin: String
    let maxPrice: Int
}

struct Flight: Decodable {
    let id: String
    let price: Int
    let note: String?
}

@MainActor
func search() async throws -> [Flight] {
    let input = try JSONEncoder().encode(Search(origin: "SCL", maxPrice: 400))
    let reply = try await Host.call("search_flights", payload: input)
    return try JSONDecoder().decode([Flight].self, from: reply)
}

do {
    let flights = try await search()
    for flight in flights {
        print(flight.id, flight.price, flight.note ?? "no note")
    }
} catch {
    print("search failed:", error.localizedDescription)
}

do {
    let reply = try await Host.call("cancel_booking", payload: Data("{}".utf8))
    print("unexpected", reply.count)
} catch HostFailure.unavailable {
    print("cancel_booking is unavailable")
} catch {
    print("other")
}

do {
    let reply = try await Host.call("empty", payload: Data())
    print("empty reply", reply.count, reply.isEmpty)
} catch {
    print("other")
}
