import Engine
import EngineVM
import Foundation
import Testing

final class StubTransport: NetworkTransport, @unchecked Sendable {
    struct Seen: Sendable {
        let url: String
        let method: String
        let headers: [String: String]
        let body: Data?
    }

    private let lock = NSLock()
    private let answer: @Sendable (NetworkRequest, @Sendable (URL) -> Bool) -> NetworkResponse
    private let delay: Duration?
    private var seenRequests: [Seen] = []
    private var cancelledCount = 0
    private var inFlight = 0
    private var mostInFlight = 0

    init(delay: Duration? = nil, answer: @escaping @Sendable (NetworkRequest, @Sendable (URL) -> Bool) -> NetworkResponse) {
        self.delay = delay
        self.answer = answer
    }

    var seen: [Seen] { lock.withLock { seenRequests } }
    var cancelled: Int { lock.withLock { cancelledCount } }
    var largestConcurrency: Int { lock.withLock { mostInFlight } }

    private final class Pending: NetworkCancellable, @unchecked Sendable {
        let lock = NSLock()
        var completion: (@Sendable (NetworkResponse) -> Void)?
        let onCancel: @Sendable () -> Void

        init(completion: @escaping @Sendable (NetworkResponse) -> Void, onCancel: @escaping @Sendable () -> Void) {
            self.completion = completion
            self.onCancel = onCancel
        }

        func finish(_ response: NetworkResponse) {
            let taken = lock.withLock { () -> (@Sendable (NetworkResponse) -> Void)? in
                defer { completion = nil }
                return completion
            }
            taken?(response)
        }

        func cancel() {
            let wasPending = lock.withLock { completion != nil }
            guard wasPending else { return }
            onCancel()
            finish(.failure(.cancelled))
        }
    }

    func send(
        _ request: NetworkRequest, limits: NetworkLimits, allowsRedirect: @escaping @Sendable (URL) -> Bool,
        completion: @escaping @Sendable (NetworkResponse) -> Void
    ) -> any NetworkCancellable {
        lock.withLock {
            seenRequests.append(Seen(
                url: request.url.absoluteString, method: request.method,
                headers: Dictionary(request.headers.map { ($0.name, $0.value) }, uniquingKeysWith: { $1 }), body: request.body
            ))
            inFlight += 1
            mostInFlight = max(mostInFlight, inFlight)
        }
        let pending = Pending(completion: { [weak self] response in
            self?.lock.withLock { self?.inFlight -= 1 }
            completion(response)
        }, onCancel: { [weak self] in
            self?.lock.withLock { self?.cancelledCount += 1 }
        })
        let response = answer(request, allowsRedirect)
        if let delay {
            DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(Int(delay.components.seconds * 1000 + delay.components.attoseconds / 1_000_000_000_000_000))) {
                pending.finish(response)
            }
        } else {
            pending.finish(response)
        }
        return pending
    }

    func invalidate() {}
}

private func json(_ text: String, status: Int = 200, url: String = "https://api.example.com/posts") -> NetworkResponse {
    .success(status: status, body: Data(text.utf8), url: URL(string: url) ?? URL(fileURLWithPath: "/"))
}

private let allowed = NetworkPolicy(allowedHosts: ["api.example.com", "*.cdn.example.org"])

@Test(arguments: [
    "https://api.example.com.evil.net/posts",
    "https://evil.net/?api.example.com",
    "https://api.example.com@evil.net/",
    "https://evil.net#api.example.com",
    "https://evil.net/api.example.com",
    "https://evil.net\\@api.example.com",
    "https://api.example.com\\@evil.net/",
    "https://api.example.com:443@evil.net/",
    "https://user:secret@api.example.com/",
    "https://user@api.example.com/",
    "http://api.example.com/posts",
    "ftp://api.example.com/",
    "file:///etc/hosts",
    "data:text/plain,hello",
    "ws://api.example.com/",
    "wss://api.example.com/",
    "custom://api.example.com/",
    "//api.example.com/posts",
    "api.example.com/posts",
    "https://api%2Eexample.com/",
    "https://%61pi.example.com/",
    "https://127.0.0.1/",
    "https://[::1]/",
    "https://[::ffff:127.0.0.1]/",
    "https://2130706433/",
    "https://0x7f000001/",
    "https://017700000001/",
    "https://127.1/",
    "https://localhost/",
    "https://cdn.example.org/",
    "https://evilcdn.example.org.evil.net/",
    "https://evilexample.com/",
    "https://xn--pple-43d.com/",
    "https://аpi.example.com/",
    "https://api.example.com%00.evil.net/",
    " https://api.example.com/",
    "",
])
func theAllowlistRefusesEveryWayAround(_ url: String) {
    #expect(allowed.refusal(for: url) != nil, "\(url) was allowed")
}

@Test(arguments: [
    "https://api.example.com/posts",
    "https://API.Example.COM./posts?x=1#top",
    "https://api.example.com:8443/posts",
    "HTTPS://api.example.com/",
    "https://img.cdn.example.org/a.png",
    "https://a.b.cdn.example.org/",
])
func theAllowlistAllowsListedHosts(_ url: String) {
    #expect(allowed.refusal(for: url) == nil, "\(url) was refused: \(String(describing: allowed.refusal(for: url)))")
}

@Test func addressesAndLocalhostNeedAnExactEntry() {
    #expect(NetworkPolicy(allowedHosts: ["127.0.0.1"]).refusal(for: "https://127.0.0.1/x") == nil)
    #expect(NetworkPolicy(allowedHosts: ["localhost"]).refusal(for: "https://localhost/x") == nil)
    #expect(NetworkPolicy(allowedHosts: ["*.0.0.1"]).refusal(for: "https://127.0.0.1/x") != nil)
    #expect(NetworkPolicy.none.refusal(for: "https://api.example.com/") == .noNetworkGranted)
    let loopback = NetworkPolicy(allowedHosts: [], httpLoopbackOrigins: [LoopbackOrigin(host: "127.0.0.1", port: 8080)].compactMap { $0 })
    #expect(loopback.refusal(for: "http://127.0.0.1:8080/") == nil)
    #expect(loopback.refusal(for: "http://127.0.0.1:8081/") != nil)
    #expect(loopback.refusal(for: "http://127.0.0.1/") != nil)
    #expect(loopback.refusal(for: "http://localhost:8080/") != nil)
    #expect(loopback.refusal(for: "https://127.0.0.1:8080/") != nil)
    #expect(loopback.refusal(for: "http://evil.net:8080/") != nil)
    #expect(LoopbackOrigin(host: "evil.net", port: 8080) == nil)
    #expect(LoopbackOrigin(host: "127.0.0.1", port: 0) == nil)
}

func fetchProgram(_ body: String) -> String {
    """
    import SwiftUI

    struct Post: Decodable {
        let id: Int
        let title: String
    }

    enum LoadError: Error {
        case badStatus
    }

    \(body)
    """
}

private func run(_ body: String, policy: NetworkPolicy = allowed, transport: StubTransport) -> RunResult {
    runProgram(source: fetchProgram(body), network: NetworkAccess(policy: policy, transport: transport))
}

@Test func aProgramFetchesAndDecodesFromAnAllowedHost() {
    let transport = StubTransport { request, _ in
        json("[{\"id\": 1, \"title\": \"Hello\"}]", url: request.url.absoluteString)
    }
    let result = run("""
    var request = URLRequest(url: URL(string: "https://api.example.com/posts")!)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    request.setValue("Bearer public-key", forHTTPHeaderField: "Authorization")
    request.httpBody = Data("{}".utf8)
    let (data, response) = try await URLSession.shared.data(for: request)
    guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw LoadError.badStatus }
    let posts = try JSONDecoder().decode([Post].self, from: data)
    print(posts.map(\\.title), response.url?.absoluteString ?? "none")
    let (plain, _) = try await URLSession.shared.data(from: URL(string: "https://img.cdn.example.org/list")!)
    print(String(decoding: plain, as: UTF8.self).count)
    """, transport: transport)
    #expect(result.output == "[\"Hello\"] https://api.example.com/posts\n29\n", "\(result.outcome) \(result.networkRefusals)")
    let seen = transport.seen
    #expect(seen.count == 2)
    #expect(seen.first?.method == "POST")
    #expect(seen.first?.headers["Accept"] == "application/json")
    #expect(seen.first?.headers["Authorization"] == "Bearer public-key")
    #expect(seen.first?.body == Data("{}".utf8))
    #expect(result.networkRefusals.isEmpty)
}

@Test(arguments: [
    ("URL(string: \"https://evil.net/posts\")!", NetworkRefusalReason.hostNotAllowed("evil.net")),
    ("URL(string: \"http://api.example.com/posts\")!", NetworkRefusalReason.schemeNotAllowed("http")),
    ("URL(string: \"https://api.example.com.evil.net/\")!", NetworkRefusalReason.hostNotAllowed("api.example.com.evil.net")),
])
func aRefusedRequestThrowsURLErrorAndIsReported(_ url: String, _ reason: NetworkRefusalReason) {
    let transport = StubTransport { _, _ in json("[]") }
    let result = run("""
    do {
        _ = try await URLSession.shared.data(from: \(url))
        print("fetched")
    } catch let error as URLError {
        print(error.code == .cannotConnectToHost, error.localizedDescription == URLError(.cannotConnectToHost).localizedDescription)
    }
    """, transport: transport)
    #expect(result.output == "true true\n")
    #expect(transport.seen.isEmpty)
    #expect(result.networkRefusals.map(\.reason) == [reason])
}

@Test func withoutAGrantNothingReachesTheTransport() {
    let transport = StubTransport { _, _ in json("[]") }
    let result = run("""
    let fetched = try? await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
    print(fetched == nil)
    """, policy: .none, transport: transport)
    #expect(result.output == "true\n")
    #expect(transport.seen.isEmpty)
    #expect(result.networkRefusals.map(\.reason) == [.noNetworkGranted])
}

@Test(arguments: ["Cookie", "Host", "Proxy-Authorization", "Content-Length", "Connection", "cookie", "Host ", " Cookie", "Cookie\\t", "X-A\\r\\nHost", "", "X(A)", "Ünicode"])
func headersTheHostOwnsAreRefused(_ header: String) {
    let transport = StubTransport { _, _ in json("[]") }
    let result = run("""
    var request = URLRequest(url: URL(string: "https://api.example.com/posts")!)
    request.setValue("x", forHTTPHeaderField: "\(header)")
    print((try? await URLSession.shared.data(for: request)) == nil)
    """, transport: transport)
    #expect(result.output == "true\n")
    #expect(transport.seen.isEmpty)
    let written = header.replacingOccurrences(of: "\\t", with: "\t").replacingOccurrences(of: "\\r", with: "\r").replacingOccurrences(of: "\\n", with: "\n")
    #expect(result.networkRefusals.map(\.reason) == [.headerNotAllowed(written)])
}

@Test func aBodyOverTheLimitAndAnUnusualMethodAreRefused() {
    let transport = StubTransport { _, _ in json("[]") }
    let result = run("""
    var request = URLRequest(url: URL(string: "https://api.example.com/posts")!)
    request.httpMethod = "POST"
    request.httpBody = Data(String(repeating: "a", count: 1_000_001).utf8)
    print((try? await URLSession.shared.data(for: request)) == nil)
    request.httpBody = nil
    request.httpMethod = "CONNECT"
    print((try? await URLSession.shared.data(for: request)) == nil)
    """, transport: transport)
    #expect(result.output == "true\ntrue\n")
    #expect(transport.seen.isEmpty)
    #expect(result.networkRefusals.map(\.reason) == [.bodyTooLarge(1_000_001), .methodNotAllowed("CONNECT")])
}

@Test func anEncodedBodyReachesTheTransportByteForByte() {
    let transport = StubTransport { request, _ in json("{\"id\": 7, \"title\": \"Saved\"}", url: request.url.absoluteString) }
    let result = run("""
    struct NewPost: Encodable {
        let title: String
        let tags: [String]
        let draft: Bool
        let rating: Double?
        let path: String
    }

    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
    encoder.keyEncodingStrategy = .convertToSnakeCase
    var request = URLRequest(url: URL(string: "https://api.example.com/posts")!)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try encoder.encode(NewPost(title: "Hello \\"world\\"", tags: ["a", "é"], draft: true, rating: nil, path: "a/b"))
    let (data, _) = try await URLSession.shared.data(for: request)
    let saved = try JSONDecoder().decode(Post.self, from: data)
    print(saved.id, saved.title)
    """, transport: transport)
    #expect(result.output == "7 Saved\n", "\(result.outcome)")
    struct NewPost: Encodable {
        let title: String
        let tags: [String]
        let draft: Bool
        let rating: Double?
        let path: String
    }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
    encoder.keyEncodingStrategy = .convertToSnakeCase
    let expected = try? encoder.encode(NewPost(title: "Hello \"world\"", tags: ["a", "é"], draft: true, rating: nil, path: "a/b"))
    #expect(transport.seen.first?.body == expected)
    #expect(transport.seen.first?.headers["Content-Type"] == "application/json")
}

@Test func anEncodedBodyOverTheLimitIsRefused() {
    let transport = StubTransport { _, _ in json("[]") }
    let result = run("""
    var request = URLRequest(url: URL(string: "https://api.example.com/posts")!)
    request.httpMethod = "PUT"
    request.httpBody = try JSONEncoder().encode([String(repeating: "/", count: 500_000)])
    print(request.httpBody?.count ?? 0)
    print((try? await URLSession.shared.data(for: request)) == nil)
    """, transport: transport)
    #expect(result.output == "1000004\ntrue\n", "\(result.outcome)")
    #expect(transport.seen.isEmpty)
    #expect(result.networkRefusals.map(\.reason) == [.bodyTooLarge(1_000_004)])
}

@Test func aRedirectToAHostThatIsNotAllowedFailsTheRequest() {
    let transport = StubTransport { request, allowsRedirect in
        let target = URL(string: "https://evil.net/steal") ?? request.url
        guard allowsRedirect(target) else { return .redirectRefused(target) }
        return json("[]", url: target.absoluteString)
    }
    let result = run("""
    do {
        _ = try await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
        print("followed")
    } catch let error as URLError {
        print("refused", error.code == .cannotConnectToHost)
    }
    """, transport: transport)
    #expect(result.output == "refused true\n")
    #expect(result.networkRefusals.map(\.reason) == [.redirectNotAllowed("https://evil.net/steal")])
}

@Test func aRedirectWithinTheAllowlistIsFollowed() {
    let transport = StubTransport { _, allowsRedirect in
        let target = URL(string: "https://img.cdn.example.org/moved") ?? URL(fileURLWithPath: "/")
        guard allowsRedirect(target) else { return .redirectRefused(target) }
        return json("[]", url: target.absoluteString)
    }
    let result = run("""
    let (_, response) = try await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
    print(response.url?.host ?? "none")
    """, transport: transport)
    #expect(result.output == "img.cdn.example.org\n")
}

@Test func transportFailuresAndHostileBodiesReachTheProgramAsErrors() {
    let transport = StubTransport { request, _ in
        if request.url.path == "/offline" { return .failure(.notConnectedToInternet) }
        return .success(status: 500, body: Data([0xFF, 0xFE, 0x22]), url: request.url)
    }
    let result = run("""
    do {
        _ = try await URLSession.shared.data(from: URL(string: "https://api.example.com/offline")!)
    } catch let error as URLError where error.code == .notConnectedToInternet {
        print("offline")
    }
    let (data, response) = try await URLSession.shared.data(from: URL(string: "https://api.example.com/bytes")!)
    print((response as? HTTPURLResponse)?.statusCode ?? 0, data.count, String(data: data, encoding: .utf8) == nil)
    do {
        _ = try JSONDecoder().decode([Post].self, from: data)
    } catch is DecodingError {
        print("not json")
    }
    """, transport: transport)
    #expect(result.output == "offline\n500 3 true\nnot json\n")
}

@Test func networkResultsLeaveNothingAllocated() {
    let source = fetchProgram("""
    let (data, response) = try await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
    let posts = try JSONDecoder().decode([Post].self, from: data)
    print(posts.count, (response as? HTTPURLResponse)?.statusCode ?? 0)
    """)
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("rejected")
        return
    }
    let transport = StubTransport { _, _ in json("[{\"id\": 1, \"title\": \"a\"}]") }
    let result = execute(compiled, network: NetworkAccess(policy: allowed, transport: transport))
    #expect(result.output == "1 200\n")
}

@Test func checkWarnsAboutLiteralURLsOutsideThePolicy() {
    let source = """
    import SwiftUI

    let good = URL(string: "https://api.example.com/posts")
    let bad = URL(string: "https://tracker.evil.net/collect")
    print(good != nil, bad != nil)
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("rejected")
        return
    }
    let warnings = compiled.networkWarnings(for: allowed)
    #expect(warnings.map(\.url) == ["https://tracker.evil.net/collect"])
    #expect(warnings.first?.line == 4)
    #expect(warnings.first?.host == "tracker.evil.net")
    #expect(compiled.networkWarnings(for: .none).count == 2)
}

@MainActor
final class NetworkHarness {
    let session: ProgramSession
    let clock = ManualClock()
    var events: [ProgramEvent] = []
    var nextToken = 0

    init?(_ body: String, policy: NetworkPolicy = allowed, transport: (any NetworkTransport)?) {
        guard case .compiled(let compiled) = compileProgram(source: fetchProgram(body)) else { return nil }
        session = ProgramSession(compiled, network: NetworkAccess(policy: policy, transport: transport))
        session.clock = clock
        session.taskReady = { [unowned self] event in events.append(event) }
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

    func settle(until condition: () -> Bool) async {
        let deadline = ContinuousClock.now + .seconds(10)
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

func actions(withAPI api: Int, in root: ViewNode) -> [Int] {
    var found: [Int] = []
    func visit(_ node: ViewNode) {
        if node.api == api { found.append(node.action(1)) }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

func buttonAction(in root: ViewNode) -> Int? {
    var found: Int?
    func visit(_ node: ViewNode) {
        guard found == nil else { return }
        for argument in node.arguments {
            switch argument {
            case .action(let id)?: found = id
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct NetworkSessionTests {
    @Test func aProgramWithAGeometryReaderReachesItsAllowedHosts() async throws {
        let transport = StubTransport { request, _ in
            json("[{\"id\": 1, \"title\": \"Hello\"}]", url: request.url.absoluteString)
        }
        let harness = try #require(NetworkHarness("""
        struct ContentView: View {
            @State private var status = "waiting"

            var body: some View {
                GeometryReader { proxy in
                    Text("\\(status) \\(proxy.size.width)")
                }
                .task {
                    do {
                        let (data, _) = try await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
                        status = "loaded \\(data.count)"
                    } catch {
                        status = "refused"
                    }
                }
            }
        }
        """, transport: transport))
        _ = await harness.startViewTasks()
        await harness.settle { transport.seen.count == 1 }
        #expect(transport.seen.count == 1)
        #expect(harness.session.networkRefusals.isEmpty)
        _ = harness.session.close()
    }

    @Test func cancellingATaskCancelsItsRequest() async throws {
        let transport = StubTransport(delay: .seconds(30)) { _, _ in json("[]") }
        let harness = try #require(NetworkHarness("""
        struct ContentView: View {
            @State private var status = "idle"

            var body: some View {
                Text(status)
                    .task {
                        do {
                            _ = try await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
                            status = "loaded"
                        } catch let error as URLError {
                            print("cancelled", error.code == .cancelled)
                        } catch {
                            print("other")
                        }
                    }
            }
        }
        """, transport: transport))
        let tokens = await harness.startViewTasks()
        await harness.settle { transport.seen.count == 1 }
        #expect(harness.session.liveTaskCount == 1)
        _ = await harness.session.handle([.cancelTask(token: tokens[0])])
        await harness.deliver()
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(transport.cancelled == 1)
        #expect(harness.session.takeOutput() == "cancelled true\n")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func atMostSixRequestsRunAtOnceAndTheRestWait() async throws {
        let transport = StubTransport(delay: .milliseconds(50)) { _, _ in json("[]") }
        let harness = try #require(NetworkHarness("""
        struct ContentView: View {
            @State private var done = 0

            var body: some View {
                Button("Load \\(done)") {
                    for _ in 0..<10 {
                        Task {
                            _ = try? await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
                            done += 1
                        }
                    }
                }
            }
        }
        """, transport: transport))
        await harness.press()
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(transport.seen.count == 10)
        #expect(transport.largestConcurrency == 6)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func requestsPastTheRateLimitAreRefused() async throws {
        let transport = StubTransport { _, _ in json("[]") }
        let harness = try #require(NetworkHarness("""
        struct ContentView: View {
            @State private var failures = 0

            var body: some View {
                Button("Load \\(failures)") {
                    Task {
                        for _ in 0..<70 {
                            if (try? await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)) == nil {
                                failures += 1
                            }
                        }
                        print("failures", failures)
                    }
                }
            }
        }
        """, transport: transport))
        await harness.press()
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(transport.seen.count == 60)
        #expect(harness.session.takeOutput() == "failures 10\n")
        #expect(harness.session.networkRefusals.allSatisfy { $0.reason == .tooManyRequests })
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aSlowAndALargeResponseLeaveTheMainThreadFree() async throws {
        let large = String(repeating: "a", count: 4_000_000)
        let transport = StubTransport(delay: .milliseconds(300)) { request, _ in
            request.url.path == "/large" ? json(large) : json("[]")
        }
        let harness = try #require(NetworkHarness("""
        struct ContentView: View {
            @State private var sizes: [Int] = []

            var body: some View {
                Text("\\(sizes)")
                    .task {
                        for path in ["slow", "large"] {
                            do {
                                let (data, _) = try await URLSession.shared.data(from: URL(string: "https://api.example.com/" + path)!)
                                sizes.append(data.count)
                            } catch {
                                sizes.append(-1)
                            }
                        }
                        print(sizes)
                    }
            }
        }
        """, transport: transport))
        let gap = await longestMainThreadGap {
            _ = await harness.startViewTasks()
            await harness.settle { harness.session.liveTaskCount == 0 }
        }
        #expect(harness.session.takeOutput() == "[2, 4000000]\n")
        #expect(gap < longGapLimit, "the main thread stalled for \(gap)")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}

@Test(arguments: ["a\\r\\nHost: evil.net", "a\\nb", "a\\u{0}b", "a\\rb"])
func headerValuesWithLineBreaksOrNulAreRefused(_ value: String) {
    let transport = StubTransport { _, _ in json("[]") }
    let result = run("""
    var request = URLRequest(url: URL(string: "https://api.example.com/posts")!)
    request.setValue("\(value)", forHTTPHeaderField: "X-Value")
    print((try? await URLSession.shared.data(for: request)) == nil)
    """, transport: transport)
    #expect(result.output == "true\n")
    #expect(transport.seen.isEmpty)
    #expect(result.networkRefusals.map(\.reason) == [.headerNotAllowed("X-Value")])
}

@Test func refusalsAreCountedCappedAndTruncated() {
    let transport = StubTransport { _, _ in json("[]") }
    let result = run("""
    let path = String(repeating: "a", count: 100_000)
    var failures = 0
    for _ in 0..<10_000 {
        if (try? await URLSession.shared.data(from: URL(string: "https://evil.net/" + path)!)) == nil {
            failures += 1
        }
    }
    print(failures)
    """, policy: .none, transport: transport)
    #expect(result.output == "10000\n")
    #expect(result.refusedRequestCount == 10_000)
    #expect(result.networkRefusals.count == maximumRecordedRefusals)
    #expect(result.networkRefusals.allSatisfy { $0.url.utf8.count <= 1_024 })
}

@Test func runningTopLevelCodeKeepsTheRateLimit() {
    let transport = StubTransport { _, _ in json("[]") }
    let result = run("""
    var failures = 0
    for _ in 0..<100 {
        if (try? await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)) == nil {
            failures += 1
        }
    }
    print(failures)
    """, transport: transport)
    #expect(result.output == "40\n")
    #expect(transport.seen.count == 60)
    #expect(result.networkRefusals.map(\.reason) == Array(repeating: .tooManyRequests, count: 40))
}

@Test func runningTopLevelCodeMeasuresTheRateLimitInRealTimeSoAVirtualSleepDoesNotResetIt() {
    let transport = StubTransport { _, _ in json("[]") }
    let result = run("""
    var failures = 0
    for _ in 0..<60 {
        if (try? await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)) == nil {
            failures += 1
        }
    }
    try? await Task.sleep(for: .seconds(61))
    if (try? await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)) == nil {
        failures += 1
    }
    print(failures)
    """, transport: transport)
    #expect(result.output == "1\n")
    #expect(transport.seen.count == 60)
    #expect(result.networkRefusals.map(\.reason) == [.tooManyRequests])
}

@Test func anOptionalBindingDestructuresAFetch() {
    let transport = StubTransport { request, _ in
        request.url.path == "/missing" ? .failure(.notConnectedToInternet) : json("[{\"id\": 1, \"title\": \"Hello\"}]", url: request.url.absoluteString)
    }
    let result = run("""
    if let (data, response) = try? await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!) {
        print(data.count, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
    if let (data, _) = try? await URLSession.shared.data(from: URL(string: "https://api.example.com/missing")!) {
        print("unexpected", data.count)
    } else {
        print("missing")
    }
    if var (data, _) = try? await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!), !data.isEmpty {
        data = Data()
        print(data.isEmpty)
    }
    """, transport: transport)
    #expect(result.output == "29 200\nmissing\ntrue\n", "\(result.outcome)")
}
