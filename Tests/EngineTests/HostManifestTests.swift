@testable import Engine
import Foundation
import Testing

private let travelManifest = """
{
  "types": {
    "Flight": {
      "type": "object",
      "properties": {"id": {"type": "string"}, "price": {"type": "integer"}, "note": {"type": ["string", "null"]}},
      "required": ["id", "price"]
    }
  },
  "data": {"trip": {"$ref": "Flight"}},
  "actions": {
    "search_flights": {
      "description": "Finds flights",
      "input": {"type": "object", "properties": {"maxPrice": {"type": "integer"}, "cabin": {"type": "string", "enum": ["economy", "business"]}}, "required": ["maxPrice"]},
      "output": {"type": "array", "items": {"$ref": "Flight"}},
      "requiresApproval": false
    },
    "book_flight": {
      "input": {"type": "object", "properties": {"flightID": {"type": "string"}}, "required": ["flightID"]},
      "output": {"type": "object", "properties": {"confirmation": {"type": "string"}}, "required": ["confirmation"]}
    },
    "log_event": {
      "input": {"type": "object", "additionalProperties": {"type": "number"}},
      "requiresApproval": false
    }
  }
}
"""

private func escaped(_ text: String) -> String {
    text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
}

private func callProgram(_ action: String, _ payload: String) -> String {
    """
    import SwiftUI
    import Capabilities

    let action = "\(action)"
    do {
        let reply = try await Host.call(action, payload: Data("\(escaped(payload))".utf8))
        print(String(data: reply, encoding: .utf8) ?? "not text")
    } catch {
        print("failed", error.localizedDescription)
    }
    """
}

private let denied = "failed Host action access was denied.\n"
private let unavailable = "failed The host action is unavailable.\n"

private func run(_ source: String, _ provider: RecordingHostProvider, manifest: HostManifest?) -> RunResult {
    runProgram(source: source, capabilities: CapabilityAccess(host: .granted(provider), manifest: manifest))
}

private func violation(in result: RunResult) -> HostContractViolation? {
    guard case .contractViolation(let violation)? = result.capabilityRefusals.first?.reason else { return nil }
    return violation
}

@Test func aManifestSurvivesItsOwnJSON() throws {
    let manifest = try HostManifest(json: travelManifest)
    #expect(manifest.actions["book_flight"]?.requiresApproval == true)
    #expect(manifest.actions["search_flights"]?.requiresApproval == false)
    #expect(try HostManifest(json: manifest.json.data()) == manifest)
}

@Test(arguments: [
    ("[1", "manifest", "is not valid JSON"),
    ("[]", "manifest", "is not an object"),
    (#"{"tools": {}}"#, "manifest.tools", "is not supported here"),
    (#"{"data": {"trip": {"type": "date"}}}"#, "data.trip.type", "\"date\" is not object, array, string, integer, number or boolean"),
    (#"{"data": {"trip": {"type": "string", "pattern": "a+"}}}"#, "data.trip.pattern", "is not supported here"),
    (#"{"data": {"trip": {"type": "array"}}}"#, "data.trip", "is an array without items"),
    (#"{"data": {"trip": {"$ref": "Trip"}}}"#, "data.trip", "refers to the type \"Trip\", which types does not declare"),
    (#"{"types": {"A": {"$ref": "B"}, "B": {"$ref": "A"}}}"#, "types.A", "refers only to itself"),
    (#"{"data": {"trip": {"type": "object", "properties": {}, "required": ["id"]}}}"#, "data.trip.required", "names \"id\", which properties does not declare"),
    (#"{"actions": {"go": {}}}"#, "actions.go", "has no input"),
    (#"{"actions": {"go": {"input": {}, "requiresApproval": "no"}}}"#, "actions.go.requiresApproval", "is not true or false"),
])
func aMalformedManifestNamesTheProblem(_ json: String, _ path: String, _ problem: String) {
    #expect(throws: HostManifestError.self) { try HostManifest(json: json) }
    do {
        _ = try HostManifest(json: json)
    } catch let error as HostManifestError {
        #expect(error.path == path)
        #expect(error.problem == problem)
    } catch {
        Issue.record("\(error)")
    }
}

@Test func aSchemaNestedTooDeepIsRefused() {
    let nested = String(repeating: #"{"type": "array", "items": "#, count: 60) + #"{"type": "string"}"# + String(repeating: "}", count: 60)
    #expect(throws: HostManifestError.self) { try HostManifest(json: #"{"data": {"deep": \#(nested)}}"#) }
}

@Test func aCallWithAValidPayloadReturnsTheReply() throws {
    let host = RecordingHostProvider(replies: ["search_flights": #"[{"id":"LA204","price":380,"extra":true}]"#])
    let result = run(callProgram("search_flights", #"{ "maxPrice": 400, "cabin": "economy" }"#), host, manifest: try HostManifest(json: travelManifest))
    #expect(result.output == #"[{"id":"LA204","price":380,"extra":true}]"# + "\n")
    #expect(host.calls.map(\.payload) == [Data(#"{"cabin":"economy","maxPrice":400}"#.utf8)])
    #expect(host.approvalRequests.isEmpty)
    #expect(result.capabilityRefusals.isEmpty)
}

@Test(arguments: [
    (#"{}"#, "maxPrice", "is missing"),
    (#"{"maxPrice": "400"}"#, "maxPrice", "is not a whole number"),
    (#"{"maxPrice": 400.5}"#, "maxPrice", "is not a whole number"),
    (#"{"maxPrice": true}"#, "maxPrice", "is not a whole number"),
    (#"{"maxPrice": 99999999999999999999}"#, "maxPrice", "is not a whole number"),
    (#"{"maxPrice": null}"#, "maxPrice", "is null"),
    (#"{"maxPrice": 1, "cabin": "first"}"#, "cabin", "is not one of economy, business"),
    (#"{"maxPrice": 1, "coupon": "FREE"}"#, "coupon", "is not declared"),
    (#"[1]"#, "the value", "is not an object"),
    (#"{"maxPrice": "#, "the value", "is not valid JSON"),
])
func aPayloadOutsideTheContractNeverReachesTheHost(_ payload: String, _ path: String, _ problem: String) throws {
    let host = RecordingHostProvider(replies: ["search_flights": "[]"])
    let result = run(callProgram("search_flights", payload), host, manifest: try HostManifest(json: travelManifest))
    #expect(result.output == unavailable)
    #expect(host.calls.isEmpty)
    let found = violation(in: result)
    #expect(found?.name == "search_flights")
    #expect(found?.part == .input)
    #expect(found?.path == path)
    #expect(found?.problem == problem)
}

@Test func theHostReceivesTheSameValueTheCheckRead() throws {
    let host = RecordingHostProvider(replies: ["book_flight": #"{"confirmation":"QX7"}"#], approves: true)
    let payload = #"{"flightID": "cheap", "flightID": "expensive"}"#
    _ = run(callProgram("book_flight", payload), host, manifest: try HostManifest(json: travelManifest))
    let approved = try #require(host.approvalRequests.first)
    let performed = try #require(host.calls.first)
    #expect(approved == performed)
    #expect(String(decoding: performed.payload, as: UTF8.self).components(separatedBy: "flightID").count == 2)
}

@Test func aReplyOutsideTheContractFailsAndTellsTheHost() throws {
    let host = RecordingHostProvider(replies: ["search_flights": #"[{"id":"A","price":1},{"id":"B"}]"#])
    let result = run(callProgram("search_flights", #"{"maxPrice": 1}"#), host, manifest: try HostManifest(json: travelManifest))
    #expect(result.output == unavailable)
    #expect(violation(in: result)?.part == .output)
    #expect(violation(in: result)?.path == "[1].price")
}

@Test func anActionIsPerformedOnlyAfterTheHostApprovesIt() throws {
    let manifest = try HostManifest(json: travelManifest)
    let source = callProgram("book_flight", #"{"flightID": "LA204"}"#)
    let refusing = RecordingHostProvider(replies: ["book_flight": #"{"confirmation":"QX7"}"#], approves: false)
    let refused = run(source, refusing, manifest: manifest)
    #expect(refused.output == denied)
    #expect(refusing.approvalRequests.first?.input["flightID"]?.string == "LA204")
    #expect(refusing.calls.isEmpty)
    #expect(refused.capabilityRefusals == [CapabilityRefusal(capability: .host, reason: .declined)])

    let approving = RecordingHostProvider(replies: ["book_flight": #"{"confirmation":"QX7"}"#], approves: true)
    #expect(run(source, approving, manifest: manifest).output == #"{"confirmation":"QX7"}"# + "\n")
    #expect(approving.calls.count == 1)
}

@Test func aCallWithoutAManifestStillNeedsApproval() {
    let host = RecordingHostProvider(replies: ["anything": "1"])
    #expect(run(callProgram("anything", "{}"), host, manifest: nil).output == denied)
    #expect(host.calls.isEmpty)
    #expect(host.approvalRequests.count == 1)
}

@Test func approvalPromptsAreLimited() throws {
    let host = RecordingHostProvider(replies: ["book_flight": #"{"confirmation":"QX7"}"#])
    let source = """
    import SwiftUI
    import Capabilities
    for _ in 0..<8 {
        _ = try? await Host.call("book_flight", payload: Data("{\\"flightID\\": \\"LA204\\"}".utf8))
    }
    """
    let result = run(source, host, manifest: try HostManifest(json: travelManifest))
    #expect(host.approvalRequests.count == HostLimits().maximumApprovalsPerMinute)
    #expect(result.capabilityRefusals.filter { $0.reason == .tooManyRequests }.count == 3)
}

@Test func namesTheManifestLacksAreRefusedWhenTheProgramRuns() throws {
    let host = RecordingHostProvider(replies: ["serch": "1"], approves: true)
    let result = run(callProgram("serch", "{}"), host, manifest: try HostManifest(json: travelManifest))
    #expect(result.output == unavailable)
    #expect(host.calls.isEmpty)
    #expect(result.capabilityRefusals == [CapabilityRefusal(capability: .host, reason: .undeclared(name: "serch"))])
}

@Test func anEmittedEventFollowsTheContract() throws {
    let manifest = try HostManifest(json: travelManifest)
    func emit(_ payload: String) -> (RunResult, RecordingHostProvider) {
        let host = RecordingHostProvider()
        let source = """
        import SwiftUI
        import Capabilities
        do { try await Host.emit("log_event", payload: "\(escaped(payload))"); print("sent") } catch { print("failed", error.localizedDescription) }
        """
        return (run(source, host, manifest: manifest), host)
    }
    let (sent, host) = emit(#"{"total": 12.5}"#)
    #expect(sent.output == "sent\n")
    #expect(host.actions == [.emit(name: "log_event", payload: #"{"total":12.5}"#)])
    let (refused, untouched) = emit("total=12")
    #expect(refused.output == unavailable)
    #expect(untouched.actions.isEmpty)
}

@Test func hostDataOutsideTheContractFailsAndTellsTheHost() throws {
    let source = """
    import SwiftUI
    import Capabilities
    do { print(try await HostData.text("trip")) } catch { print("failed", error.localizedDescription) }
    """
    func read(_ value: String) throws -> RunResult {
        runProgram(source: source, capabilities: CapabilityAccess(
            hostData: .granted(FixedHostDataProvider(strings: ["trip": value])), manifest: try HostManifest(json: travelManifest)
        ))
    }
    #expect(try read(#"{"id":"A","price":3,"note":null}"#).output == #"{"id":"A","price":3,"note":null}"# + "\n")
    let refused = try read(#"{"id":"A"}"#)
    #expect(refused.output == "failed The requested host data is unavailable.\n")
    #expect(violation(in: refused)?.path == "price")
    #expect(violation(in: refused)?.part == .data)
}

private func diagnostics(_ call: String) throws -> [Diagnostic] {
    let source = """
    import SwiftUI
    import Capabilities

    _ = try? await \(call)
    """
    switch compileProgram(source: source, manifest: try HostManifest(json: travelManifest)) {
    case .compiled: return []
    case .rejected(let diagnostics): return diagnostics
    }
}

@Test func theCompilerChecksWrittenNamesAgainstTheManifest() throws {
    #expect(try diagnostics(#"Host.call("search_flights", payload: Data())"#).isEmpty)
    #expect(try diagnostics(#"Host.emit("log_event", payload: "{}")"#).isEmpty)
    #expect(try diagnostics(#"HostData.next("trip")"#).isEmpty)

    let misspelled = try #require(try diagnostics(#"Host.call("serch_flights", payload: Data())"#).first)
    #expect(misspelled.code == .unknownName)
    #expect(misspelled.line == 4)
    #expect(misspelled.column == 26)
    #expect(misspelled.item == "host action \"serch_flights\", which the host does not declare")
    #expect(misspelled.alternative == "use one of \"search_flights\", \"book_flight\"")

    #expect(try diagnostics(#"HostData.read("tripp")"#).first?.alternative == "use one of \"trip\"")
    #expect(try diagnostics(#"Host.emit("book_flight", payload: "{}")"#).first?.alternative == "write try await Host.call(\"book_flight\", payload: data)")
    #expect(try diagnostics(#"Host.call("log_event", payload: Data())"#).first?.alternative == "write try await Host.emit(\"log_event\", payload: text)")
}

@Test func theStreamingCompilerChecksTheManifest() throws {
    let compiler = StreamingCompiler(manifest: try HostManifest(json: travelManifest))
    _ = compiler.append("""
    import SwiftUI
    import Capabilities
    struct ContentView: View {
        var body: some View { Text("Trip").task { _ = try? await HostData.read("trips") } }
    }

    """)
    guard case .rejected(let diagnostics) = compiler.finish() else {
        Issue.record("an undeclared key compiled")
        return
    }
    #expect(diagnostics.first?.alternative == "use one of \"trip\"")
}

@Test func jsonValuesKeepTheirKinds() throws {
    let value = try JSONValue(parsing: #"{"a": 1, "b": 1.5, "c": true, "d": null, "e": ["x"], "f": 1.0}"#)
    #expect(value["a"] == .integer(1))
    #expect(value["b"] == .number(1.5))
    #expect(value["c"] == .bool(true))
    #expect(value["d"]?.isNull == true)
    #expect(value["e"]?[0]?.string == "x")
    #expect(value["e"]?[1] == nil)
    #expect(value["f"]?.int == 1)
    #expect(JSONValue.number(.infinity).text() == "null")
    #expect(throws: JSONSyntaxError.self) { try JSONValue(parsing: "{") }
}

@Test(arguments: [
    #"{"a": 1e400}"#, #"{"a": -1e999}"#, #"{"a": [-1e400]}"#,
    String(repeating: "[", count: 65) + String(repeating: "]", count: 65),
    String(repeating: #"{"a":"#, count: 400) + "1" + String(repeating: "}", count: 400),
])
func jsonOverTheLimitsIsRefusedBeforeTheHostSeesIt(payload: String) async throws {
    #expect(throws: JSONSyntaxError.self) { try JSONValue(parsing: payload) }
    let manifest = try HostManifest(json: #"{"actions": {"any": {"input": {}, "output": {}}}}"#)
    let host = RecordingHostProvider(replies: ["any": "1"], approves: true)
    let result = run(callProgram("any", payload), host, manifest: manifest)
    #expect(result.output == unavailable)
    #expect(violation(in: result)?.problem == "is not valid JSON")
    #expect(host.approvalRequests.isEmpty)
}

private let smallStackBytes = 256 * 1_024

private func resultOnAStack<Value: Sendable>(ofBytes bytes: Int, _ work: @escaping @Sendable () -> Value) async -> Value {
    await withCheckedContinuation { continuation in
        let thread = Thread { continuation.resume(returning: work()) }
        thread.stackSize = bytes
        thread.start()
    }
}

@Test(arguments: [String.Encoding.utf16LittleEndian, .utf16BigEndian, .utf32LittleEndian, .utf32BigEndian])
func deepJSONCannotHideBehindAnotherTextEncoding(encoding: String.Encoding) throws {
    let deep = "[\"\u{122}\"," + String(repeating: "[", count: 200) + String(repeating: "]", count: 200) + "]"
    let payload = try #require(deep.data(using: encoding))
    #expect(throws: JSONSyntaxError.self) { try JSONValue(parsing: payload) }
    let manifest = try HostManifest(json: #"{"actions": {"any": {"input": {}, "output": {}}}}"#)
    guard case .refused(.contractViolation) = prepareHostAction(.call(name: "any", payload: payload), manifest: manifest) else {
        Issue.record("the payload reached the approval")
        return
    }
}

@Test func anApprovalShowsAPayloadThatIsNotJSON() {
    #expect(HostCall(name: "pay", payload: Data("send 100".utf8)).input == .string("send 100"))
    #expect(HostCall(name: "pay", payload: Data((String(repeating: "[", count: 65) + String(repeating: "]", count: 65)).utf8)).input.string?.count == 130)
}

@Test func theKeysReadLastAreTheOnesRemembered() {
    var seen = SeenHostData()
    for index in 0..<64 { seen.record(Data("\(index)".utf8), forKey: "k\(index)") }
    seen.record(Data("again".utf8), forKey: "k0")
    seen.record(Data("new".utf8), forKey: "k64")
    #expect(seen["k0"] == Data("again".utf8))
    #expect(seen["k1"] == nil)
    #expect(seen["k64"] == Data("new".utf8))
}

@Test(arguments: [("[", "[]", "]"), (#"{"a":"#, "{}", "}")])
func theDeepestAllowedJSONIsCheckedOnASmallStack(open: String, center: String, close: String) async throws {
    let manifest = try HostManifest(json: ##"{"types": {"List": {"type": "array", "items": {"$ref": "List"}}, "Tree": {"type": "object", "additionalProperties": {"$ref": "Tree"}}}, "data": {"[": {"$ref": "List"}, "{\"a\":": {"$ref": "Tree"}}}"##)
    let deep = Data((String(repeating: open, count: 63) + center + String(repeating: close, count: 63)).utf8)
    let isAccepted = await resultOnAStack(ofBytes: smallStackBytes) {
        manifest.dataViolation(deep, forKey: open) == nil && (try? JSONValue(parsing: deep).data()) == deep
    }
    #expect(isAccepted)
}

@Test func theApprovedPayloadIsTheCheckedOneWhenKeysLookAlike() throws {
    let manifest = try HostManifest(json: #"{"actions": {"pay": {"input": {"type": "object", "properties": {"\u00e9": {"type": "integer"}}, "required": ["\u00e9"]}, "output": {}}}}"#)
    let host = RecordingHostProvider(replies: ["pay": "1"], approves: true)
    _ = run(callProgram("pay", #"{"\u00e9": 1, "e\u0301": 2}"#), host, manifest: manifest)
    let sent = try #require(host.calls.first)
    let received = try #require(try JSONSerialization.jsonObject(with: sent.payload) as? NSDictionary)
    #expect(received.count == 1)
    #expect(received.allValues.first as? Int == sent.input["é"]?.int)
    #expect(host.approvalRequests == host.calls)
}

@Test(arguments: [("Maybe", true), ("Alias", true), ("Plain", false), ("PlainAlias", false), ("Anything", true)])
func nullIsAcceptedThroughANamedTypeOnlyWhenItAllowsNull(type: String, acceptsNull: Bool) throws {
    let manifest = try HostManifest(json: ##"""
    {
      "types": {
        "Maybe": {"type": ["integer", "null"]}, "Alias": {"$ref": "Plain", "nullable": true},
        "Plain": {"type": "integer"}, "PlainAlias": {"$ref": "Plain"}, "Anything": {}
      },
      "data": {"value": {"type": "array", "items": {"$ref": "\##(type)"}}}
    }
    """##)
    #expect((manifest.dataViolation(Data("[1, null]".utf8), forKey: "value") == nil) == acceptsNull)
    #expect(manifest.dataViolation(Data("[1, 2]".utf8), forKey: "value") == nil)
}

@Test(arguments: [true, false])
func aCallCancelledAtTheLastMomentNeverReachesTheHost(needsApproval: Bool) async {
    let host = RecordingHostProvider(replies: ["pay": "1"], approves: true)
    let prepared = PreparedHostAction(action: .call(name: "pay", payload: Data("{}".utf8)), needsApproval: needsApproval, manifest: nil)
    let answer = await Task {
        if !needsApproval { withUnsafeCurrentTask { $0?.cancel() } }
        return await answerUnlessCancelled(to: prepared, immediate: nil, from: host, limits: HostLimits()) { isApproved in
            withUnsafeCurrentTask { $0?.cancel() }
            return isApproved
        }
    }.value
    #expect(answer == nil)
    #expect(host.approvalRequests.count == (needsApproval ? 1 : 0))
    #expect(host.calls.isEmpty)
}

private struct SlowHost: HostProvider, HostDataProvider {
    func perform(_ action: HostAction) async throws {}

    func approve(_ call: HostCall) async -> Bool { true }

    func respond(to call: HostCall) async throws -> Data {
        await Task.yield()
        return Data("reply".utf8)
    }

    func readData(forKey key: String) async throws -> Data { Data("read".utf8) }

    func nextData(forKey key: String, after last: Data?) async throws -> Data {
        await Task.yield()
        return Data("next".utf8)
    }
}

@Test func hostsAnswerEvenWhenEveryThreadIsWaitingForThem() async {
    let source = """
    import SwiftUI
    import Capabilities

    let reply = try await Host.call("any", payload: Data())
    let next = try await HostData.next("any")
    print(String(data: reply, encoding: .utf8) ?? "", String(data: next, encoding: .utf8) ?? "")
    """
    let outputs = await withTaskGroup(of: String.self) { group in
        for _ in 0..<(ProcessInfo.processInfo.activeProcessorCount * 2) {
            group.addTask {
                runProgram(source: source, capabilities: CapabilityAccess(hostData: .granted(SlowHost()), host: .granted(SlowHost()))).output
            }
        }
        return await group.reduce(into: []) { $0.append($1) }
    }
    #expect(outputs.allSatisfy { $0 == "reply next\n" }, "\(outputs)")
}

@Test func aProgramFullOfUndeclaredNamesGetsAShortAnswer() throws {
    let name = String(repeating: "x", count: 400)
    let source = "import SwiftUI\nimport Capabilities\n" + (0..<200).map { "_ = try? await HostData.read(\"\(name)\($0)\")" }.joined(separator: "\n") + "\n"
    guard case .rejected(let diagnostics) = compileProgram(source: source, manifest: try HostManifest(json: travelManifest)) else {
        Issue.record("accepted")
        return
    }
    #expect(diagnostics.count == 20)
    #expect(diagnostics.allSatisfy { $0.item.count < 300 })
}

@Test func numbersAreWrittenAsShortAsTheyAreRead() throws {
    for text in ["4.8", "0.1", "-2.5", "1e-07", "123456.789", "61.97", "1e+30", "1e+300", "5e-324"] {
        let value = try JSONValue(parsing: text)
        #expect(try JSONValue(parsing: value.data()) == value)
    }
    #expect(try JSONValue(parsing: "[4.8,0.1,-2.5,61.97]").text() == "[4.8,0.1,-2.5,61.97]")
    #expect(try JSONValue(parsing: "-0.0").double?.sign == .minus)
}

@Test func aHostReadsExactlyTheNumbersItWasSent() {
    var value = 0.1
    for _ in 0..<2_000 {
        value = (value * 1_103.515_245 + 12.345).truncatingRemainder(dividingBy: 100_000)
        let object = JSONValue.array([.number(value)]).foundationObject as? [Double]
        #expect(object == [value])
    }
}
