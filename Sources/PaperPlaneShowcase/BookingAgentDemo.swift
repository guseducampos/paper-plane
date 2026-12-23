import Foundation
import PaperPlane
import PaperPlaneAgent

public struct AgentScript: Sendable {
    let manifestJSON: String
    let hostData: [String: String]
    let replies: [String]
    let tools: @Sendable (HostDataFeed) -> [String: AgentToolbox.Tool]

    func toolbox(
        approve: @escaping AgentToolbox.Approval = { _ in false },
        onAction: @escaping @Sendable (HostAction) -> Void = { _ in }
    ) throws -> AgentToolbox {
        let feed = HostDataFeed(strings: hostData)
        return try AgentToolbox(manifest: try HostManifest(json: manifestJSON), data: feed, tools: tools(feed), approve: approve, onAction: onAction)
    }
}

enum BookingAgentDemo {
    static func demo(pace: Double = 1) -> ShowcaseDemo {
        demo(running: script(pace: pace))
    }

    static func demo(running script: AgentScript) -> ShowcaseDemo {
        ShowcaseDemo(
            id: "booking-agent",
            title: "Booking Agent",
            subtitle: "A card that runs tools and reports back",
            symbol: "airplane.departure",
            section: .intelligentUI,
            badges: ["PaperPlaneAgent", "Host.call", "Approval", "HostData.next", "Scripted model"],
            macOSFitNote: "A scripted model writes the card. Its search, booking and gate updates go through typed JSON tools, and the app asks before it books.",
            preferredStyle: .chatCard,
            chatPrompt: "Find me a flight from New York to Lisbon on Friday, under $700",
            files: [SourceFile(name: "ContentView.swift", content: card)],
            defaultHostData: hostData,
            defaultLocationFixture: nil,
            allowedNetworkHosts: [],
            agent: script
        )
    }

    private static func script(pace: Double) -> AgentScript {
        AgentScript(
            manifestJSON: manifest,
            hostData: hostData,
            replies: [
                "Here are Friday's flights to Lisbon. Set your limit and pick one, and I'll ask before I book it.\n\n```swift card\n\(card)\n```",
                "Your fare includes one cabin bag and one personal item. A checked bag is $60 if you add it before check-in opens.",
            ],
            tools: { tools(updating: $0, pace: pace) }
        )
    }

    private static let hostData = ["gate_status": #"{"gate":"Not assigned","status":"On time"}"#]

    static let manifest = """
    {
      "types": {
        "Flight": {
          "type": "object",
          "properties": {
            "id": {"type": "string"},
            "airline": {"type": "string"},
            "departs": {"type": "string", "description": "local time"},
            "hours": {"type": "number"},
            "stops": {"type": "integer"},
            "price": {"type": "integer", "description": "US dollars"}
          },
          "required": ["id", "airline", "departs", "hours", "stops", "price"]
        }
      },
      "data": {
        "gate_status": {
          "description": "Gate and status of the booked flight",
          "type": "object",
          "properties": {"gate": {"type": "string"}, "status": {"type": "string"}},
          "required": ["gate", "status"]
        }
      },
      "actions": {
        "search_flights": {
          "description": "Finds flights on Friday from New York to Lisbon",
          "input": {"type": "object", "properties": {"maxPrice": {"type": "integer"}}, "required": ["maxPrice"]},
          "output": {"type": "array", "items": {"$ref": "Flight"}},
          "requiresApproval": false
        },
        "book_flight": {
          "description": "Books a flight and charges the saved card",
          "input": {"type": "object", "properties": {"flight": {"type": "string"}, "price": {"type": "integer"}}, "required": ["flight", "price"]},
          "output": {"type": "object", "properties": {"confirmation": {"type": "string"}, "seat": {"type": "string"}}, "required": ["confirmation", "seat"]}
        }
      }
    }
    """

    private struct Flight: Codable, Sendable {
        let id: String
        let airline: String
        let departs: String
        let hours: Double
        let stops: Int
        let price: Int
    }

    private static let flights = [
        Flight(id: "TP 204", airline: "TAP Air Portugal", departs: "18:05", hours: 6.8, stops: 0, price: 612),
        Flight(id: "UA 64", airline: "United", departs: "19:40", hours: 6.9, stops: 0, price: 684),
        Flight(id: "IB 418", airline: "Iberia", departs: "17:20", hours: 10.5, stops: 1, price: 498),
        Flight(id: "DL 272", airline: "Delta", departs: "21:15", hours: 6.7, stops: 0, price: 745),
    ]

    private static func tools(updating feed: HostDataFeed, pace: Double) -> [String: AgentToolbox.Tool] {
        [
            "search_flights": { call in
                try await Task.sleep(for: .milliseconds(450 * pace))
                let limit = call.input["maxPrice"]?.int ?? 0
                return try JSONValue(encoding: flights.filter { $0.price <= limit }.sorted { $0.price < $1.price })
            },
            "book_flight": { call in
                try await Task.sleep(for: .milliseconds(900 * pace))
                guard let id = call.input["flight"]?.string, let flight = flights.first(where: { $0.id == id }),
                      call.input["price"]?.int == flight.price else {
                    throw HostCapabilityFailure.unavailable
                }
                Task { await announceTheGate(in: feed, pace: pace) }
                return .object(["confirmation": .string("QX7-LIS"), "seat": .string("14A")])
            },
        ]
    }

    private static func announceTheGate(in feed: HostDataFeed, pace: Double) async {
        for (delay, status) in [(4.0, "On time"), (5.0, "Boarding")] {
            guard (try? await Task.sleep(for: .seconds(delay * pace))) != nil else { return }
            feed.update("gate_status", to: Data(#"{"gate":"B 31","status":"\#(status)"}"#.utf8))
        }
    }

    static let card = """
    import SwiftUI
    import Capabilities

    struct Flight: Codable, Equatable, Identifiable {
        let airline: String
        let departs: String
        let hours: Double
        let id: String
        let price: Int
        let stops: Int
    }

    struct SearchFlightsInput: Codable, Equatable {
        let maxPrice: Int
    }

    struct BookFlightInput: Codable, Equatable {
        let flight: String
        let price: Int
    }

    struct Booking: Codable, Equatable {
        let confirmation: String
        let seat: String
    }

    struct GateStatus: Codable, Equatable {
        let gate: String
        let status: String
    }

    struct FlightRow: View {
        let flight: Flight
        let isSelected: Bool

        var body: some View {
            HStack(spacing: 10) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? .blue : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(flight.airline)
                        .font(.subheadline)
                        .bold()
                    Text("\\(flight.id) at \\(flight.departs), \\(flight.stops == 0 ? "nonstop" : "\\(flight.stops) stop")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("$\\(flight.price)")
                    .font(.headline)
                    .monospacedDigit()
            }
            .padding(10)
            .background(isSelected ? Color.blue.opacity(0.12) : Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
        }
    }

    struct BookedView: View {
        let flight: Flight
        let booking: Booking
        @State private var gate: GateStatus?

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                Label("Booked", systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .foregroundStyle(.green)
                Text("\\(flight.airline) \\(flight.id), Friday at \\(flight.departs)")
                    .font(.subheadline)
                LabeledContent("Confirmation", value: booking.confirmation)
                LabeledContent("Seat", value: booking.seat)
                LabeledContent("Gate", value: gate?.gate ?? "Checking")
                LabeledContent("Status", value: gate?.status ?? "Checking")
                Button("Ask about baggage") {
                    Task { try? await Host.sendPrompt("What baggage is included?") }
                }
                .buttonStyle(.bordered)
            }
            .task {
                do {
                    while true {
                        let update = try await HostData.next("gate_status")
                        gate = try JSONDecoder().decode(GateStatus.self, from: update)
                    }
                } catch {
                    gate = GateStatus(gate: "Unavailable", status: "Unavailable")
                }
            }
        }
    }

    struct ContentView: View {
        @State private var maxPrice = 700.0
        @State private var flights: [Flight] = []
        @State private var selection: String?
        @State private var booking: Booking?
        @State private var isWorking = false
        @State private var message = ""

        var selected: Flight? {
            flights.first { $0.id == selection }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 14) {
                Text("New York to Lisbon")
                    .font(.title3)
                    .bold()
                if let booking, let selected {
                    BookedView(flight: selected, booking: booking)
                } else {
                    search
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .task(id: Int(maxPrice)) {
                await find()
            }
        }

        var search: some View {
            VStack(alignment: .leading, spacing: 12) {
                LabeledContent("Up to", value: "$\\(Int(maxPrice))")
                Slider(value: $maxPrice, in: 450...800, step: 50)
                ForEach(flights) { flight in
                    Button {
                        selection = flight.id
                    } label: {
                        FlightRow(flight: flight, isSelected: flight.id == selection)
                    }
                    .buttonStyle(.plain)
                }
                if !message.isEmpty {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button(isWorking ? "Booking" : "Book") {
                    Task { await book() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(selected == nil || isWorking)
            }
        }

        func find() async {
            do {
                let input = SearchFlightsInput(maxPrice: Int(maxPrice))
                let reply = try await Host.call("search_flights", payload: JSONEncoder().encode(input))
                flights = try JSONDecoder().decode([Flight].self, from: reply)
                message = flights.isEmpty ? "No flights at this price." : ""
            } catch {
                if !Task.isCancelled { message = "The search did not work. Try another price." }
            }
        }

        func book() async {
            guard let selected else { return }
            isWorking = true
            message = ""
            do {
                let input = BookFlightInput(flight: selected.id, price: selected.price)
                let reply = try await Host.call("book_flight", payload: JSONEncoder().encode(input))
                booking = try JSONDecoder().decode(Booking.self, from: reply)
            } catch HostFailure.denied {
                message = "Nothing was booked."
            } catch {
                message = "The booking did not work."
            }
            isWorking = false
        }
    }
    """
}
