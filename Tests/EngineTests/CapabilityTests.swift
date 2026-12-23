@testable import Capabilities
import Engine
import EngineIR
@testable import EngineResolve
import EngineVM
import Foundation
import SwiftParser
import SwiftSyntax
import Testing

private let capabilityRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

private let stubDirectory = capabilityRoot.appending(path: "Sources/Capabilities")

final class StubLocationProvider: LocationProvider, @unchecked Sendable {
    enum Behavior: Sendable {
        case answer(LocationFix)
        case fail(any Error)
        case wait
        case answerOnABackgroundThread(LocationFix)
    }

    private let lock = NSLock()
    private let behavior: Behavior
    private var askedCount = 0
    private var cancelledCount = 0
    private var mainThreadCalls = 0
    private var waiting: [CheckedContinuation<LocationFix, any Error>] = []

    init(_ behavior: Behavior) {
        self.behavior = behavior
    }

    var asked: Int { lock.withLock { askedCount } }
    var cancelled: Int { lock.withLock { cancelledCount } }
    var callsOnTheMainThread: Int { lock.withLock { mainThreadCalls } }
    var waitingCount: Int { lock.withLock { waiting.count } }

    private func isOnTheMainThread() -> Bool {
        pthread_main_np() != 0
    }

    func currentLocation() async throws -> LocationFix {
        let onMain = isOnTheMainThread()
        lock.withLock {
            askedCount += 1
            if onMain { mainThreadCalls += 1 }
        }
        switch behavior {
        case .answer(let fix):
            return fix
        case .fail(let error):
            throw error
        case .answerOnABackgroundThread(let fix):
            return try await withCheckedThrowingContinuation { continuation in
                DispatchQueue(label: "stub-location-provider").asyncAfter(deadline: .now() + .milliseconds(20)) {
                    continuation.resume(returning: fix)
                }
            }
        case .wait:
            return try await withTaskCancellationHandler {
                try await withCheckedThrowingContinuation { continuation in
                    lock.withLock { waiting.append(continuation) }
                }
            } onCancel: {
                lock.withLock { cancelledCount += 1 }
            }
        }
    }

    func answerEveryWaitingCall(with fix: LocationFix) {
        let taken = lock.withLock { () -> [CheckedContinuation<LocationFix, any Error>] in
            defer { waiting = [] }
            return waiting
        }
        taken.forEach { $0.resume(returning: fix) }
    }
}

final class ImmediateLocationProvider: LocationProvider, @unchecked Sendable {
    private let lock = NSLock()
    private var asynchronousCalls = 0

    var askedAsynchronously: Int { lock.withLock { asynchronousCalls } }

    func answerAvailableAtOnce() -> Result<LocationFix, LocationFailure>? {
        .failure(.unavailable)
    }

    func currentLocation() async throws -> LocationFix {
        lock.withLock { asynchronousCalls += 1 }
        throw LocationFailure.unavailable
    }
}

private let office = LocationFix(latitude: 37.3349, longitude: -122.009, horizontalAccuracy: 5, timestamp: Date(timeIntervalSince1970: 1_700_000_000))

private func locationProgram(_ body: String) -> String {
    """
    import SwiftUI
    import Capabilities

    \(body)
    """
}

private func run(_ body: String, location: LocationAccess, stepQuantum: Int = .max) -> RunResult {
    runProgram(source: locationProgram(body), stepQuantum: stepQuantum, capabilities: CapabilityAccess(location: location))
}

private let printsOneFix = """
do {
    let fix = try await Location.current()
    print(fix.coordinate.latitude, fix.coordinate.longitude, fix.horizontalAccuracy, fix.timestamp.timeIntervalSince1970)
} catch {
    print(error, error.localizedDescription)
}
"""

@Test func aGrantedProgramReceivesTheProvidersFixAndItsTimestamp() {
    let provider = StubLocationProvider(.answer(office))
    let result = run(printsOneFix, location: .granted(provider))
    #expect(result.output == "37.3349 -122.009 5.0 1700000000.0\n", "\(result.outcome)")
    #expect(provider.asked == 1)
    #expect(provider.callsOnTheMainThread == 0)
    #expect(result.capabilityRefusals.isEmpty)
}

@Test func withoutAGrantTheProviderIsNeverAskedAndTheProgramIsDenied() {
    let provider = StubLocationProvider(.answer(office))
    let ungranted = run(printsOneFix, location: LocationAccess(isGranted: false, provider: provider))
    #expect(ungranted.output == "denied Location access was denied.\n")
    #expect(provider.asked == 0)
    #expect(ungranted.capabilityRefusals == [CapabilityRefusal(capability: .location, reason: .notGranted)])
    let unprovided = run(printsOneFix, location: LocationAccess(isGranted: true, provider: nil))
    #expect(unprovided.output == "denied Location access was denied.\n")
    #expect(unprovided.capabilityRefusals == [CapabilityRefusal(capability: .location, reason: .noProvider)])
    let byDefault = runProgram(source: locationProgram(printsOneFix))
    #expect(byDefault.output == "denied Location access was denied.\n")
}

private struct HostDetail: LocalizedError {
    var errorDescription: String? { "kCLErrorDomain at /Users/someone/secret" }
}

@Test(arguments: [
    (LocationFailure.unavailable as any Error, "unavailable The location is unavailable."),
    (LocationFailure.denied as any Error, "denied Location access was denied."),
    (HostDetail() as any Error, "unavailable The location is unavailable."),
    (URLError(.timedOut) as any Error, "unavailable The location is unavailable."),
    (CancellationError() as any Error, "unavailable The location is unavailable."),
])
func providerErrorsReachTheProgramAsFixedFailures(_ error: any Error, _ expected: String) {
    let provider = StubLocationProvider(.fail(error))
    let result = run(printsOneFix, location: .granted(provider))
    #expect(result.output == expected + "\n")
}

@Test(arguments: [
    LocationFix(latitude: .nan, longitude: 0, horizontalAccuracy: 5, timestamp: Date(timeIntervalSince1970: 0)),
    LocationFix(latitude: 91, longitude: 0, horizontalAccuracy: 5, timestamp: Date(timeIntervalSince1970: 0)),
    LocationFix(latitude: 0, longitude: -180.5, horizontalAccuracy: 5, timestamp: Date(timeIntervalSince1970: 0)),
    LocationFix(latitude: 0, longitude: .infinity, horizontalAccuracy: 5, timestamp: Date(timeIntervalSince1970: 0)),
    LocationFix(latitude: 0, longitude: 0, horizontalAccuracy: -1, timestamp: Date(timeIntervalSince1970: 0)),
    LocationFix(latitude: 0, longitude: 0, horizontalAccuracy: .nan, timestamp: Date(timeIntervalSince1970: 0)),
    LocationFix(latitude: 0, longitude: 0, horizontalAccuracy: 1, timestamp: Date(timeIntervalSince1970: .infinity)),
    LocationFix(latitude: 0, longitude: 0, horizontalAccuracy: 1, timestamp: Date(timeIntervalSince1970: 1e12)),
])
func implausibleFixesFromTheProviderAreUnavailable(_ fix: LocationFix) {
    let result = run(printsOneFix, location: .granted(StubLocationProvider(.answer(fix))))
    #expect(result.output == "unavailable The location is unavailable.\n")
}

@Test func aCoarseProviderRoundsWhatTheProgramSees() {
    let coarse = CoarseLocationProvider(wrapping: StubLocationProvider(.answer(office)), gridDegrees: 0.1, minimumAccuracy: 1_000)
    let result = run("""
    let fix = try await Location.current()
    print(fix.coordinate.latitude.formatted(.number.precision(.fractionLength(3))), fix.coordinate.longitude.formatted(.number.precision(.fractionLength(3))), fix.horizontalAccuracy)
    """, location: .granted(coarse))
    #expect(result.output == "37.300 -122.000 1000.0\n", "\(result.outcome)")
}

@Test func topLevelCallsPastTheRateLimitAreUnavailableWithoutAskingTheProvider() {
    let provider = StubLocationProvider(.answer(office))
    let result = run("""
    var unavailable = 0
    for _ in 0..<13 {
        do {
            _ = try await Location.current()
        } catch Location.Failure.unavailable {
            unavailable += 1
        }
    }
    print(unavailable)
    """, location: .granted(provider))
    #expect(result.output == "3\n", "\(result.outcome)")
    #expect(provider.asked == 10)
    #expect(result.capabilityRefusals == Array(repeating: CapabilityRefusal(capability: .location, reason: .tooManyRequests), count: 3))
    #expect(result.refusedCapabilityCount == 3)
}

@Test func afterOneTimeoutLaterTopLevelCallsFailAtOnce() {
    var limits = LocationLimits()
    limits.timeout = .milliseconds(200)
    let provider = StubLocationProvider(.wait)
    let start = ContinuousClock.now
    let result = run("""
    for _ in 0..<5 {
        do {
            _ = try await Location.current()
        } catch {
            print(error.localizedDescription)
        }
    }
    """, location: .granted(provider, limits: limits))
    #expect(ContinuousClock.now - start < .seconds(2))
    #expect(result.output == String(repeating: "The location is unavailable.\n", count: 5))
    #expect(provider.asked == 1)
    #expect(result.capabilityRefusals == Array(repeating: CapabilityRefusal(capability: .location, reason: .providerTimedOut), count: 4))
}

@Test func afterOneStuckRequestLaterTopLevelRequestsFailAtOnce() {
    let transport = StubTransport(delay: .seconds(60)) { _, _ in .failure(.badServerResponse) }
    var policy = NetworkPolicy(allowedHosts: ["api.example.com"])
    policy.limits.timeout = .milliseconds(100)
    let start = ContinuousClock.now
    let result = runProgram(source: fetchProgram("""
    for _ in 0..<3 {
        do {
            _ = try await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
        } catch let error as URLError {
            print(error.code == .timedOut)
        }
    }
    """), network: NetworkAccess(policy: policy, transport: transport))
    #expect(ContinuousClock.now - start < .seconds(8))
    #expect(result.output == "true\ntrue\ntrue\n", "\(result.outcome)")
    #expect(transport.seen.count == 1)
}

@Test(arguments: [
    ("import SwiftUI\n\nstruct ContentView: View {\n    var body: some View {\n        Map()\n    }\n}\n", true),
    ("import SwiftUI\n\nstruct ContentView: View {\n    var body: some View {\n        Marker(\"A\", systemImage: \"pin\")\n    }\n}\n", true),
    ("import SwiftUI\n\nstruct ContentView: View {\n    var body: some View {\n        MapPin()\n    }\n}\n", true),
    ("let view = MKMapView()\nprint(view)\n", true),
    ("let manager = CLLocationManager()\nprint(manager)\n", false),
    ("import SwiftUI\nlet place: CLLocationCoordinate2D? = nil\nprint(place == nil)\n", false),
    ("import SwiftUI\nlet geocoder = CLGeocoder()\n", false),
])
func mapKitAndCoreLocationNamesPointAtTheCapability(_ source: String, _ isMapKit: Bool) throws {
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("accepted \(source)")
        return
    }
    let alternative = isMapKit ? mapKitAlternative : coreLocationAlternative
    #expect(diagnostics.first?.alternative == alternative, "\(diagnostics.map(\.item)) \(diagnostics.map(\.alternative))")
    #expect(alternative.contains("Location.current()"))
    #expect(!isMapKit || alternative.contains("maps are not available yet"))
}

@Test func manyTopLevelRunsAtOnceAnswerWithoutWaitingForTheTimeout() async throws {
    guard case .compiled(let compiled) = compileProgram(source: locationProgram(printsOneFix)) else {
        Issue.record("the program did not compile")
        return
    }
    let outputs = await withTaskGroup(of: String.self) { group in
        for _ in 0..<48 {
            group.addTask {
                let provider = StubLocationProvider(.answerOnABackgroundThread(office))
                return execute(compiled, capabilities: CapabilityAccess(location: .granted(provider))).output
            }
        }
        return await group.reduce(into: [String]()) { $0.append($1) }
    }
    let runsThatWaitedForTheTimeout = outputs.filter { $0 == "unavailable The location is unavailable.\n" }.count
    #expect(runsThatWaitedForTheTimeout == 0)
    #expect(outputs.allSatisfy { $0 == "37.3349 -122.009 5.0 1700000000.0\n" })
}

@Test func theFixtureProviderParsesTheHarnessFormat() async throws {
    #expect(FixedLocationProvider(fixture: "denied")?.answer == .failure(.denied))
    #expect(FixedLocationProvider(fixture: "unavailable")?.answer == .failure(.unavailable))
    #expect(FixedLocationProvider(fixture: "pending")?.answer == .never)
    #expect(FixedLocationProvider(fixture: "37.3349,-122.009,5,1700000000")?.answer == .fix(office))
    #expect(FixedLocationProvider(fixture: "1,2") == nil)
    #expect(FixedLocationProvider(demoCoordinate: "1,2")?.answer == .fixAtAnswerTime(latitude: 1, longitude: 2, horizontalAccuracy: 0))
    #expect(FixedLocationProvider(demoCoordinate: "1,2,30")?.answer == .fixAtAnswerTime(latitude: 1, longitude: 2, horizontalAccuracy: 30))
    #expect(FixedLocationProvider(demoCoordinate: "37.3349,-122.009,5,1700000000")?.answer == .fix(office))
    #expect(FixedLocationProvider(demoCoordinate: "91,2") == nil)
    #expect(FixedLocationProvider(demoCoordinate: "north") == nil)
}

private enum FixtureOutcome: Equatable {
    case denied, unavailable, pending, fix(Double, Double, Double, Double), malformed
}

private func stubOutcome(_ text: String) -> FixtureOutcome {
    switch LocationFixture.parse(text) {
    case .denied?: .denied
    case .unavailable?: .unavailable
    case .pending?: .pending
    case .fix(let latitude, let longitude, let accuracy, let seconds)?: .fix(latitude, longitude, accuracy, seconds)
    case nil: .malformed
    }
}

private func engineOutcome(_ text: String) -> FixtureOutcome {
    switch FixedLocationProvider(fixture: text)?.answer {
    case .failure(.denied)?: .denied
    case .failure(.unavailable)?: .unavailable
    case .never?: .pending
    case .fix(let fix)?: .fix(fix.latitude, fix.longitude, fix.horizontalAccuracy, fix.timestamp.timeIntervalSince1970)
    case .fixAtAnswerTime?: .malformed
    case nil: .malformed
    }
}

@Test(arguments: [
    "denied", "unavailable", "pending", "37.3349,-122.009,5,1700000000", " 1 , 2 , 3 , 4 ", "-90,180,0,-1e11", "0,0,0,0",
    "1,2", "1,2,3", "1,2,3,4,5", "1,,3,4", "1,2,3,x", "a,b,c,d", "91,0,5,0", "0,-180.5,5,0", "0,0,-1,0", "0,0,1,1e12",
    "nan,0,1,0", "0,inf,1,0", "", "north", "Denied", "denied ", "1;2;3;4",
])
func theStubAndTheEngineReadEveryFixtureTheSameWay(_ fixture: String) {
    #expect(stubOutcome(fixture) == engineOutcome(fixture), "\(fixture.debugDescription)")
}

@Test func malformedFixturesAreMalformedInBoth() {
    for fixture in ["1,2", "1,2,3,x", "91,0,5,0", "north"] {
        #expect(stubOutcome(fixture) == .malformed)
        #expect(engineOutcome(fixture) == .malformed)
    }
}

private struct InterfaceReader {
    var lines: [String] = []

    mutating func read(_ file: SourceFileSyntax) {
        readStatements(file.statements)
    }

    private mutating func readStatements(_ statements: CodeBlockItemListSyntax) {
        for item in statements {
            guard case .decl(let declaration) = item.item else { continue }
            if let ifConfig = declaration.as(IfConfigDeclSyntax.self) {
                for clause in ifConfig.clauses {
                    if case .statements(let nested)? = clause.elements {
                        readStatements(nested)
                    }
                }
            } else if let enumeration = declaration.as(EnumDeclSyntax.self), isPublic(enumeration.modifiers) {
                let path = "\(capabilityModuleName).\(enumeration.name.text)"
                lines.append("\(path): enum")
                readMembers(enumeration.memberBlock, path: path, isEnum: true)
            } else if let structure = declaration.as(StructDeclSyntax.self), isPublic(structure.modifiers) {
                let path = "\(capabilityModuleName).\(structure.name.text)"
                lines.append("\(path): struct, \(conformances(structure.inheritanceClause))")
                readMembers(structure.memberBlock, path: path, isEnum: false)
            } else if let alias = declaration.as(TypeAliasDeclSyntax.self), isPublic(alias.modifiers) {
                lines.append("\(capabilityModuleName).\(alias.name.text): typealias \(alias.initializer.value.trimmedDescription)")
            }
        }
    }

    private mutating func readMembers(_ block: MemberBlockSyntax, path: String, isEnum: Bool) {
        for member in block.members {
            let declaration = member.decl
            if let structure = declaration.as(StructDeclSyntax.self), isPublic(structure.modifiers) {
                let nested = "\(path).\(structure.name.text)"
                lines.append("\(nested): struct, \(conformances(structure.inheritanceClause))")
                readMembers(structure.memberBlock, path: nested, isEnum: false)
            } else if let enumeration = declaration.as(EnumDeclSyntax.self), isPublic(enumeration.modifiers) {
                let nested = "\(path).\(enumeration.name.text)"
                lines.append("\(nested): enum, \(conformances(enumeration.inheritanceClause))")
                readMembers(enumeration.memberBlock, path: nested, isEnum: true)
            } else if let cases = declaration.as(EnumCaseDeclSyntax.self), isEnum {
                lines += cases.elements.map { "\(path).\($0.name.text): case" }
            } else if let variable = declaration.as(VariableDeclSyntax.self), isPublic(variable.modifiers) {
                readVariable(variable, path: path)
            } else if let initializer = declaration.as(InitializerDeclSyntax.self), isPublic(initializer.modifiers) {
                let params = initializer.signature.parameterClause.parameters
                    .map { $0.with(\.trailingComma, nil).trimmedDescription.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
                    .joined(separator: ", ")
                lines.append("\(path).init: init (\(params))")
            } else if let function = declaration.as(FunctionDeclSyntax.self), isPublic(function.modifiers) {
                let attributes = function.attributes.map { $0.trimmedDescription }.joined(separator: " ")
                let isStatic = function.modifiers.contains { $0.name.tokenKind == .keyword(.static) }
                let parameters = function.signature.parameterClause.trimmedDescription
                let effects = function.signature.effectSpecifiers?.trimmedDescription ?? ""
                let result = function.signature.returnClause?.type.trimmedDescription ?? "Void"
                let signature = [attributes, isStatic ? "static" : "", "func", parameters, effects, "->", result].filter { !$0.isEmpty }.joined(separator: " ")
                lines.append("\(path).\(function.name.text): \(signature)")
            }
        }
    }

    private mutating func readVariable(_ variable: VariableDeclSyntax, path: String) {
        let keyword = variable.bindingSpecifier.text
        for binding in variable.bindings {
            guard let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text else { continue }
            let type = binding.typeAnnotation?.type.trimmedDescription ?? "?"
            lines.append("\(path).\(name): \(keyword) \(type)")
            guard let accessor = binding.accessorBlock, let switchExpression = firstSwitch(in: Syntax(accessor)) else { continue }
            for switchCase in switchExpression.cases {
                guard let caseItem = switchCase.as(SwitchCaseSyntax.self),
                      case .case(let label) = caseItem.label,
                      let pattern = label.caseItems.first?.pattern.as(ExpressionPatternSyntax.self)?.expression.as(MemberAccessExprSyntax.self),
                      let literal = caseItem.statements.first?.item.as(StringLiteralExprSyntax.self) else { continue }
                let text = literal.segments.compactMap { $0.as(StringSegmentSyntax.self)?.content.text }.joined()
                lines.append("\(path).\(name)[\(pattern.declName.baseName.text)]: \"\(text)\"")
            }
        }
    }

    private func firstSwitch(in node: Syntax) -> SwitchExprSyntax? {
        if let found = node.as(SwitchExprSyntax.self) { return found }
        for child in node.children(viewMode: .sourceAccurate) {
            if let found = firstSwitch(in: child) { return found }
        }
        return nil
    }

    private func isPublic(_ modifiers: DeclModifierListSyntax) -> Bool {
        modifiers.contains { $0.name.tokenKind == .keyword(.public) }
    }

    private func conformances(_ clause: InheritanceClauseSyntax?) -> String {
        (clause?.inheritedTypes.map { $0.type.trimmedDescription } ?? []).sorted().joined(separator: ", ")
    }
}

@Test func capabilityInterfaceMatchesTheStub() throws {
    let files = try FileManager.default.contentsOfDirectory(at: stubDirectory, includingPropertiesForKeys: nil)
        .filter { $0.pathExtension == "swift" }
        .sorted { $0.lastPathComponent < $1.lastPathComponent }
    #expect(!files.isEmpty)
    var reader = InterfaceReader()
    for file in files {
        reader.read(Parser.parse(source: try String(contentsOf: file, encoding: .utf8)))
    }
    #expect(reader.lines == capabilityInterfaceLines(), "stub:\n\(reader.lines.joined(separator: "\n"))\nresolver:\n\(capabilityInterfaceLines().joined(separator: "\n"))")
}

@Test func everyCapabilityFieldHasAResolvedType() {
    let types = CapabilityTypes()
    for structure in [types.coordinate, types.fix] {
        for field in structure.fields {
            if case .void = field.type {
                Issue.record("\(structure.name).\(field.name) has no type")
            }
        }
    }
    #expect(types.fix.fields.map(\.name) == ["coordinate", "horizontalAccuracy", "timestamp"])
    #expect(types.failure.cases.map(\.name) == ["denied", "unavailable"])
}

@Test func theInterfaceCheckNoticesAMemberTheResolverLacks() {
    var reader = InterfaceReader()
    reader.read(Parser.parse(source: """
    public enum Location {
        public struct Fix: Sendable, Equatable {
            public let altitude: Double
        }
    }
    """))
    #expect(reader.lines.contains("Capabilities.Location.Fix.altitude: let Double"))
    #expect(!capabilityInterfaceLines().contains("Capabilities.Location.Fix.altitude: let Double"))
}

private let coreLocationRoot = capabilityRoot

private func coreLocationUses(in line: Substring) -> [String] {
    let code = line.replacingOccurrences(of: #""(?:[^"\\]|\\.)*""#, with: "\"\"", options: .regularExpression)
    var found: [String] = []
    if code.range(of: #"^\s*import\s+(CoreLocation|MapKit)\b"#, options: .regularExpression) != nil {
        found.append("import")
    }
    for token in code.split(whereSeparator: { !$0.isLetter && !$0.isNumber && $0 != "_" }) {
        let name = String(token)
        if name.count > 2, name.hasPrefix("CL") || name.hasPrefix("MK"), name.dropFirst(2).first?.isUppercase == true, name.contains(where: \.isLowercase) {
            found.append(name)
        }
    }
    return found
}

@Test func engineTargetsStayFreeOfCoreLocation() throws {
    let targets = ["PaperPlane", "Engine", "EngineSwiftUI", "EngineVM", "EngineResolve", "EngineCompile", "EngineBytecode", "EngineIR", "EngineParse", "EngineDiagnostics", "Capabilities"]
    var offenders: [String] = []
    for target in targets {
        let directory = coreLocationRoot.appending(path: "Sources/\(target)")
        let files = (FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil)?.compactMap { $0 as? URL } ?? [])
            .filter { $0.pathExtension == "swift" && !$0.path.contains("/Generated/") }
        #expect(!files.isEmpty, "no sources found for \(target)")
        for file in files {
            let source = try String(contentsOf: file, encoding: .utf8)
            for (number, line) in source.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                for use in coreLocationUses(in: line) where !isNamedInATable(use, line: line) {
                    offenders.append("\(target)/\(file.lastPathComponent):\(number + 1) \(use)")
                }
            }
        }
    }
    #expect(offenders.isEmpty, "CoreLocation or MapKit in an engine target: \(offenders.joined(separator: ", "))")
}

private func isNamedInATable(_ use: String, line: Substring) -> Bool {
    use != "import" && line.contains("\"\(use)\"")
}

@Test func theCoreLocationCheckFindsUses() {
    #expect(coreLocationUses(in: "import CoreLocation") == ["import"])
    #expect(coreLocationUses(in: "import MapKit") == ["import"])
    #expect(coreLocationUses(in: "let manager = CLLocationManager()") == ["CLLocationManager"])
    #expect(coreLocationUses(in: "let text = \"CLLocation\"").isEmpty)
    #expect(coreLocationUses(in: "let closed = CLOSED").isEmpty)
}

@MainActor
final class LocationHarness {
    let session: ProgramSession
    let clock = ManualClock()
    var events: [ProgramEvent] = []
    var nextToken = 0
    var refused: [CapabilityRefusal] = []

    init?(_ body: String, location: LocationAccess, stepQuantum: Int = .max) {
        guard case .compiled(let compiled) = compileProgram(source: locationProgram(body)) else { return nil }
        session = ProgramSession(compiled, stepQuantum: stepQuantum, capabilities: CapabilityAccess(location: location))
        session.clock = clock
        session.taskReady = { [unowned self] event in events.append(event) }
        session.capabilityRefused = { [unowned self] refusal in refused.append(refusal) }
    }

    func deliver() async {
        var rounds = 0
        while !events.isEmpty, rounds < 1000 {
            rounds += 1
            let batch = events
            events = []
            _ = await session.handle(batch)
        }
    }

    func settle(within limit: Duration = .seconds(10), until condition: () -> Bool) async {
        let deadline = ContinuousClock.now + limit
        while !condition(), ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(5))
            clock.advance(by: .zero)
            await deliver()
        }
    }

    func startViewTasks() async -> [Int] {
        guard case .rendered(let node) = session.outcome else { return [] }
        var tokens: [Int] = []
        for action in actions(withAPI: -42, in: node) {
            nextToken += 1
            tokens.append(nextToken)
            _ = await session.handle([.startTask(action: action, token: nextToken)])
        }
        await deliver()
        return tokens
    }

    func press() async {
        guard case .rendered(let node) = session.outcome, let action = buttonAction(in: node) else {
            Issue.record("no button")
            return
        }
        _ = await session.handle([.action(action)])
        await deliver()
    }
}

private let locatingView = """
struct ContentView: View {
    @State private var status = "waiting"

    var body: some View {
        Text(status)
            .task {
                do {
                    let fix = try await Location.current()
                    status = "at \\(fix.coordinate.latitude)"
                    print(status)
                } catch is CancellationError {
                    print("cancelled")
                } catch {
                    print("failed", error.localizedDescription)
                }
            }
    }
}
"""

private func shownText(_ session: ProgramSession) -> String? {
    guard case .rendered(let node) = session.outcome else { return nil }
    func find(_ node: ViewNode) -> String? {
        for argument in node.arguments {
            switch argument {
            case .string(let text)?: return text
            case .view(let child)?: if let found = find(child) { return found }
            case .views(let children)?:
                for child in children {
                    if let found = find(child) { return found }
                }
            default: continue
            }
        }
        return nil
    }
    return find(node)
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct LocationSessionTests {
    @Test func aTaskReceivesTheFixInABatchAndTheViewShowsIt() async throws {
        let provider = StubLocationProvider(.answerOnABackgroundThread(office))
        let harness = try #require(LocationHarness(locatingView, location: .granted(provider)))
        _ = await harness.startViewTasks()
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(harness.session.takeOutput() == "at 37.3349\n")
        #expect(provider.asked == 1)
        #expect(provider.callsOnTheMainThread == 0)
        #expect(shownText(harness.session) == "at 37.3349")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aDeniedTaskReportsTheRefusalToTheHost() async throws {
        let provider = StubLocationProvider(.answer(office))
        let harness = try #require(LocationHarness(locatingView, location: LocationAccess(isGranted: false, provider: provider)))
        _ = await harness.startViewTasks()
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(harness.session.takeOutput() == "failed Location access was denied.\n")
        #expect(provider.asked == 0)
        #expect(harness.refused == [CapabilityRefusal(capability: .location, reason: .notGranted)])
        #expect(harness.session.capabilityRefusals == harness.refused)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func cancellingAWaitingTaskThrowsCancellationAndCancelsTheProvider() async throws {
        let provider = StubLocationProvider(.wait)
        let harness = try #require(LocationHarness(locatingView, location: .granted(provider)))
        let tokens = await harness.startViewTasks()
        await harness.settle { provider.waitingCount == 1 }
        #expect(harness.session.liveTaskCount == 1)
        _ = await harness.session.handle([.cancelTask(token: tokens[0])])
        await harness.deliver()
        await harness.settle { harness.session.liveTaskCount == 0 && provider.cancelled == 1 }
        #expect(harness.session.takeOutput() == "cancelled\n")
        #expect(provider.cancelled == 1)
        provider.answerEveryWaitingCall(with: office)
        try? await Task.sleep(for: .milliseconds(20))
        await harness.deliver()
        #expect(harness.session.takeOutput() == "")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aProviderThatNeverAnswersTimesOutAsUnavailable() async throws {
        let provider = StubLocationProvider(.wait)
        let harness = try #require(LocationHarness(locatingView, location: .granted(provider)))
        _ = await harness.startViewTasks()
        await harness.settle { provider.waitingCount == 1 }
        harness.clock.advance(by: .seconds(29))
        await harness.deliver()
        #expect(harness.session.liveTaskCount == 1)
        harness.clock.advance(by: .seconds(1))
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(harness.session.takeOutput() == "failed The location is unavailable.\n")
        await harness.settle(within: .seconds(2)) { provider.cancelled == 1 }
        #expect(provider.cancelled == 1)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aViewThatLeavesEndsItsWaitingTask() async throws {
        let provider = StubLocationProvider(.wait)
        let harness = try #require(LocationHarness("""
        struct Waiting: View {
            var body: some View {
                Text("waiting")
                    .task {
                        do {
                            _ = try await Location.current()
                            print("located")
                        } catch {
                            print(error is CancellationError)
                        }
                    }
            }
        }

        struct ContentView: View {
            @State private var shown = true

            var body: some View {
                VStack {
                    Button("Hide") { shown = false }
                    if shown {
                        Waiting()
                    }
                }
            }
        }
        """, location: .granted(provider)))
        let tokens = await harness.startViewTasks()
        await harness.settle { provider.waitingCount == 1 }
        await harness.press()
        _ = await harness.session.handle([.cancelTask(token: tokens[0])])
        await harness.deliver()
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(harness.session.takeOutput() == "true\n")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func twoCallsInFlightEachGetTheirOwnAnswer() async throws {
        let provider = StubLocationProvider(.wait)
        let harness = try #require(LocationHarness("""
        struct ContentView: View {
            @State private var answers: [Double] = []

            var body: some View {
                Button("Locate \\(answers.count)") {
                    for index in 0..<2 {
                        Task {
                            let fix = try await Location.current()
                            answers.append(fix.horizontalAccuracy)
                            print(index, fix.horizontalAccuracy, answers.count)
                        }
                    }
                }
            }
        }
        """, location: .granted(provider)))
        await harness.press()
        await harness.settle { provider.waitingCount == 2 }
        #expect(harness.session.liveTaskCount == 2)
        provider.answerEveryWaitingCall(with: office)
        await harness.settle { harness.session.liveTaskCount == 0 }
        let lines = harness.session.takeOutput().split(separator: "\n").sorted()
        #expect(lines == ["0 5.0 1", "1 5.0 2"] || lines == ["0 5.0 2", "1 5.0 1"], "\(lines)")
        #expect(provider.asked == 2)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func callsPastTheConcurrencyLimitAreUnavailable() async throws {
        let provider = StubLocationProvider(.wait)
        let harness = try #require(LocationHarness("""
        struct ContentView: View {
            @State private var failures = 0

            var body: some View {
                Button("Locate \\(failures)") {
                    for _ in 0..<6 {
                        Task {
                            do {
                                _ = try await Location.current()
                            } catch {
                                failures += 1
                                print(error.localizedDescription)
                            }
                        }
                    }
                }
            }
        }
        """, location: .granted(provider)))
        await harness.press()
        await harness.settle { provider.waitingCount == 4 && harness.session.liveTaskCount == 4 }
        #expect(provider.asked == 4)
        #expect(harness.refused == Array(repeating: CapabilityRefusal(capability: .location, reason: .tooManyInFlight), count: 2))
        #expect(harness.session.takeOutput() == "The location is unavailable.\nThe location is unavailable.\n")
        provider.answerEveryWaitingCall(with: office)
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aLoopThatAsksForeverIsBoundedByTheRateLimitAndLeavesTheMainThreadFree() async throws {
        let provider = StubLocationProvider(.answer(office))
        let harness = try #require(LocationHarness("""
        struct ContentView: View {
            @State private var tries = 0

            var body: some View {
                Text("tries")
                    .task {
                        while !Task.isCancelled {
                            _ = try? await Location.current()
                            tries += 1
                        }
                        print("stopped")
                    }
            }
        }
        """, location: .granted(provider)))
        var tokens: [Int] = []
        let start = ContinuousClock.now
        let gap = await longestMainThreadGap {
            tokens = await harness.startViewTasks()
            await harness.settle(within: .milliseconds(300)) { false }
        }
        #expect(provider.asked == 10)
        #expect(harness.session.refusedCapabilityCount > 0)
        #expect(harness.session.capabilityRefusals.count <= maximumRecordedCapabilityRefusals)
        _ = await harness.session.handle([.cancelTask(token: tokens[0])])
        await harness.settle(within: .seconds(2)) { harness.session.liveTaskCount == 0 }
        #expect(harness.session.liveTaskCount == 0)
        #expect(harness.session.takeOutput() == "stopped\n")
        #expect(gap < longGapLimit, "the main thread stalled for \(gap)")
        #expect(ContinuousClock.now - start < .seconds(5))
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func tenThousandConcurrentCallsStopAtTheTaskLimit() async throws {
        let provider = StubLocationProvider(.wait)
        let harness = try #require(LocationHarness("""
        struct ContentView: View {
            var body: some View {
                Button("Flood") {
                    for _ in 0..<10_000 {
                        Task { _ = try? await Location.current() }
                    }
                }
            }
        }
        """, location: .granted(provider)))
        let start = ContinuousClock.now
        await harness.press()
        await harness.settle(within: .seconds(3)) { harness.session.failure != nil }
        #expect(harness.session.failure?.reason == .tooManyTasks)
        #expect(provider.asked <= LocationLimits().maximumConcurrentRequests)
        #expect(ContinuousClock.now - start < .seconds(5))
        _ = harness.session.close()
    }

    @Test(arguments: [1, 3])
    func pausesDoNotChangeWhatATaskSees(stepQuantum: Int) async throws {
        let body = """
        struct ContentView: View {
            @State private var seen: [Double] = []

            var body: some View {
                Text("\\(seen.count)")
                    .task {
                        for _ in 0..<3 {
                            var total = 0.0
                            for step in 0..<5 { total += Double(step) }
                            do {
                                let fix = try await Location.current()
                                seen.append(fix.coordinate.latitude + total)
                            } catch {
                                seen.append(-1)
                            }
                        }
                        print(seen)
                    }
            }
        }
        """
        let whole = try #require(LocationHarness(body, location: .granted(StubLocationProvider(.answer(office)))))
        _ = await whole.startViewTasks()
        await whole.settle { whole.session.liveTaskCount == 0 }
        let sliced = try #require(LocationHarness(body, location: .granted(StubLocationProvider(.answer(office))), stepQuantum: stepQuantum))
        _ = await sliced.startViewTasks()
        await sliced.settle { sliced.session.liveTaskCount == 0 }
        let expected = whole.session.takeOutput()
        #expect(expected == "[47.3349, 47.3349, 47.3349]\n")
        #expect(sliced.session.takeOutput() == expected)
        _ = whole.session.close()
        _ = sliced.session.close()
    }

    @Test func anAnswerAfterTheSessionClosedIsDroppedAndTheSessionIsReleased() async throws {
        let provider = StubLocationProvider(.wait)
        weak var weakSession: ProgramSession?
        do {
            let harness = try #require(LocationHarness(locatingView, location: .granted(provider)))
            weakSession = harness.session
            _ = await harness.startViewTasks()
            await harness.settle { provider.waitingCount == 1 }
            #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }
        await Task.yield()
        provider.answerEveryWaitingCall(with: office)
        try? await Task.sleep(for: .milliseconds(50))
        #expect(weakSession == nil)
        #expect(provider.cancelled == 1)
    }

    @Test func aSessionWithACallInFlightIsReleasedWithoutClosing() async throws {
        let provider = StubLocationProvider(.wait)
        weak var weakSession: ProgramSession?
        do {
            let harness = try #require(LocationHarness(locatingView, location: .granted(provider)))
            weakSession = harness.session
            _ = await harness.startViewTasks()
            await harness.settle { provider.waitingCount == 1 }
        }
        try? await Task.sleep(for: .milliseconds(20))
        #expect(weakSession == nil)
        provider.answerEveryWaitingCall(with: office)
        try? await Task.sleep(for: .milliseconds(20))
    }

    @Test func anAnswerThatArrivedWinsOverALaterCancel() async throws {
        let provider = StubLocationProvider(.wait)
        let harness = try #require(LocationHarness(locatingView, location: .granted(provider)))
        let tokens = await harness.startViewTasks()
        await harness.settle { provider.waitingCount == 1 }
        provider.answerEveryWaitingCall(with: office)
        let deadline = ContinuousClock.now + .seconds(5)
        while harness.events.isEmpty, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(5))
        }
        let resumes = harness.events
        harness.events = []
        #expect(!resumes.isEmpty)
        _ = await harness.session.handle([.cancelTask(token: tokens[0])] + resumes)
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(harness.session.takeOutput() == "at 37.3349\n")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func releasingASessionWithoutClosingCancelsItsWaitingProvider() async throws {
        let provider = StubLocationProvider(.wait)
        weak var weakSession: ProgramSession?
        do {
            let harness = try #require(LocationHarness(locatingView, location: .granted(provider)))
            weakSession = harness.session
            _ = await harness.startViewTasks()
            await harness.settle { provider.waitingCount == 1 }
        }
        let deadline = ContinuousClock.now + .seconds(2)
        while provider.cancelled == 0, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(5))
        }
        #expect(weakSession == nil)
        #expect(provider.cancelled == 1)
    }

    @Test func releasingASessionWithoutClosingCancelsItsRequest() async throws {
        let transport = StubTransport(delay: .seconds(60)) { _, _ in .failure(.badServerResponse) }
        weak var weakSession: ProgramSession?
        do {
            let harness = try #require(NetworkHarness("""
            struct ContentView: View {
                var body: some View {
                    Text("loading")
                        .task {
                            _ = try? await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
                        }
                }
            }
            """, transport: transport))
            weakSession = harness.session
            _ = await harness.startViewTasks()
            await harness.settle { transport.seen.count == 1 }
        }
        #expect(weakSession == nil)
        #expect(transport.cancelled == 1)
    }

    @Test func anAnswerAvailableAtOnceResumesOnTheClockBeforeALaterYield() async throws {
        let provider = ImmediateLocationProvider()
        let harness = try #require(LocationHarness("""
        struct ContentView: View {
            var body: some View {
                Button("Start") {
                    Task {
                        _ = try? await Location.current()
                        print("A")
                    }
                    Task {
                        await Task.yield()
                        print("B")
                    }
                }
            }
        }
        """, location: .granted(provider)))
        await harness.press()
        #expect(harness.session.takeOutput() == "")
        harness.clock.advance(by: .zero)
        await harness.deliver()
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(harness.session.takeOutput() == "A\nB\n")
        #expect(provider.askedAsynchronously == 0)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: [true, false])
    func aCancelDuringTheTurnOfAnAnswerGivenAtOnceThrowsCancellation(granted: Bool) async throws {
        let access: LocationAccess = granted ? .granted(FixedLocationProvider(.fix(office))) : .none
        let harness = try #require(LocationHarness(locatingView, location: access))
        let tokens = await harness.startViewTasks()
        #expect(harness.session.liveTaskCount == 1)
        _ = await harness.session.handle([.cancelTask(token: tokens[0])])
        harness.clock.advance(by: .zero)
        await harness.deliver()
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(harness.session.takeOutput() == "cancelled\n")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func eachSessionHasItsOwnGrantAndRateLimit() async throws {
        let provider = StubLocationProvider(.answer(office))
        let granted = try #require(LocationHarness(locatingView, location: .granted(provider)))
        let ungranted = try #require(LocationHarness(locatingView, location: .none))
        _ = await granted.startViewTasks()
        _ = await ungranted.startViewTasks()
        await granted.settle { granted.session.liveTaskCount == 0 }
        await ungranted.settle { ungranted.session.liveTaskCount == 0 }
        #expect(granted.session.takeOutput() == "at 37.3349\n")
        #expect(ungranted.session.takeOutput() == "failed Location access was denied.\n")
        #expect(provider.asked == 1)
        _ = granted.session.close()
        _ = ungranted.session.close()
    }
}
}

private func selectedDevice(from listing: String, runtime: String, name: String) throws -> String {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/bin/bash")
    process.arguments = ["-c", "source \"$0\"; select_device \"$1\" \"$2\"", capabilityRoot.appending(path: "Scripts/ios-common.sh").path, runtime, name]
    let input = Pipe()
    let output = Pipe()
    process.standardInput = input
    process.standardOutput = output
    try process.run()
    input.fileHandleForWriting.write(Data(listing.utf8))
    try input.fileHandleForWriting.close()
    process.waitUntilExit()
    return String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
}

@Test func theIOSScriptsFindTheDeviceUnderARepeatedRuntimeHeader() throws {
    let listing = """
    == Devices ==
    -- iOS 26.4 --
        iPhone 17 (11111111-1111-1111-1111-111111111111) (Shutdown)
    -- iOS 27.2 --
        iPhone Duo (22222222-2222-2222-2222-222222222222) (Shutdown)
    -- iOS 27.2 --
        iPhone 17 Pro (33333333-3333-3333-3333-333333333333) (Shutdown)
        iPhone 17 (44444444-4444-4444-4444-444444444444) (Shutdown)
    -- iOS 27.3 --
        iPhone 17 (55555555-5555-5555-5555-555555555555) (Shutdown)
    """
    #expect(try selectedDevice(from: listing, runtime: "iOS 27.2", name: "iPhone 17") == "44444444-4444-4444-4444-444444444444")
    #expect(try selectedDevice(from: listing, runtime: "iOS 26.4", name: "iPhone 17") == "11111111-1111-1111-1111-111111111111")
    #expect(try selectedDevice(from: listing, runtime: "iOS 27.2", name: "iPhone 16").isEmpty)
}
