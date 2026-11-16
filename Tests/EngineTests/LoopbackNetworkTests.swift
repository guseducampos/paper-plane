import Engine
import EngineVM
import Foundation
import Testing

private func loopbackPolicy(_ servers: [LoopbackServer], limits: NetworkLimits = NetworkLimits()) -> NetworkPolicy {
    NetworkPolicy(allowedHosts: [], limits: limits, httpLoopbackOrigins: servers.compactMap { LoopbackOrigin(host: "127.0.0.1", port: $0.port) })
}

private func jsonReply(_ text: String) -> LoopbackReply {
    .respond(status: 200, headers: [("Content-Type", "application/json")], body: Data(text.utf8))
}

private func redirect(to location: String) -> LoopbackReply {
    .respond(status: 302, headers: [("Location", location)], body: Data())
}

private func shownTexts(in root: ViewNode) -> [String] {
    var found: [String] = []
    func visit(_ node: ViewNode) {
        if node.api == -1 {
            found.append(node.arguments.map { argument -> String in
                switch argument {
                case .string(let text)?: text
                case .int(let value)?: String(value)
                default: ""
                }
            }.joined())
        }
        for argument in node.arguments {
            switch argument {
            case .string(let text)? where node.api != -1: found.append(text)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private func labeledAction(_ label: String, in root: ViewNode) -> Int? {
    var result: Int?
    func visit(_ node: ViewNode) {
        guard result == nil else { return }
        let labels = node.arguments.compactMap { argument -> String? in
            if case .string(let text)? = argument { return text }
            return nil
        }
        if labels.contains(label), let id = node.arguments.compactMap({ argument -> Int? in
            if case .action(let id)? = argument { return id }
            return nil
        }).first {
            result = id
            return
        }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return result
}

@MainActor
private func waitFor(seconds: Int = 10, _ condition: () -> Bool) async {
    let deadline = ContinuousClock.now + .seconds(seconds)
    while !condition(), ContinuousClock.now < deadline {
        try? await Task.sleep(for: .milliseconds(5))
    }
}

private func fetchView(_ url: String, expecting code: String = "cancelled") -> String {
    """
    struct ContentView: View {
        @State private var status = "loading"

        var body: some View {
            Text(status)
                .task {
                    do {
                        let (data, response) = try await URLSession.shared.data(from: URL(string: "\(url)")!)
                        status = "\\((response as? HTTPURLResponse)?.statusCode ?? 0) \\(data.count)"
                    } catch let error as URLError {
                        print(error.code == .\(code))
                        status = "failed"
                    } catch {
                        status = "other"
                    }
                }
        }
    }
    """
}

extension NetworkHarness {
    var shown: [String] {
        guard case .rendered(let node) = session.outcome else { return [] }
        return shownTexts(in: node)
    }

    func press(_ label: String) async {
        guard case .rendered(let node) = session.outcome, let action = labeledAction(label, in: node) else {
            Issue.record("no button \(label)")
            return
        }
        _ = await session.handle([.action(action)])
        await deliver()
    }

    func runViewTasks() async {
        _ = await startViewTasks()
        await settle { session.liveTaskCount == 0 }
    }
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized, .timeLimit(.minutes(1)))
struct LoopbackNetworkTests {
    @Test func aResponseFromTheServerReachesTheProgramDecoded() async throws {
        let server = try #require(LoopbackServer { _ in jsonReply("[{\"id\": 1, \"title\": \"Hello\"}, {\"id\": 2, \"title\": \"World\"}]") })
        defer { server.stop() }
        let harness = try #require(NetworkHarness("""
        struct ContentView: View {
            @State private var titles: [String] = []
            @State private var status = "loading"

            var body: some View {
                VStack {
                    Text(status)
                    ForEach(titles, id: \\.self) { title in
                        Text(title)
                    }
                }
                .task {
                    do {
                        let (data, response) = try await URLSession.shared.data(from: URL(string: "\(server.base)/posts")!)
                        titles = try JSONDecoder().decode([Post].self, from: data).map(\\.title)
                        status = "loaded \\((response as? HTTPURLResponse)?.statusCode ?? 0)"
                    } catch {
                        status = "failed"
                    }
                }
            }
        }
        """, policy: loopbackPolicy([server]), transport: nil))
        await harness.runViewTasks()
        #expect(harness.shown.first == "loaded 200")
        #expect(harness.shown.contains("Hello") && harness.shown.contains("World"))
        #expect(server.requests.map(\.path) == ["/posts"])
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aBodyOverTheLimitIsCutOffWhileItArrives() async throws {
        let server = try #require(LoopbackServer { _ in .streamForever(chunk: 16_384) })
        defer { server.stop() }
        var limits = NetworkLimits()
        limits.maximumResponseBytes = 64_000
        let harness = try #require(NetworkHarness(fetchView("\(server.base)/huge", expecting: "dataLengthExceedsMaximum"), policy: loopbackPolicy([server], limits: limits), transport: nil))
        await harness.runViewTasks()
        #expect(harness.session.takeOutput() == "true\n")
        await waitFor { server.endedStreams == 1 }
        #expect(server.endedStreams == 1, "the client kept reading")
        #expect(server.bytesSent < 8_000_000, "the server sent \(server.bytesSent) bytes before the client closed")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: [true, false])
    func aRedirectToAHostOutsideThePolicyIsRefusedBeforeConnecting(toOtherPort: Bool) async throws {
        let target = try #require(LoopbackServer { _ in jsonReply("stolen") })
        defer { target.stop() }
        let location = toOtherPort ? "\(target.base)/steal" : "https://example.com/steal"
        let server = try #require(LoopbackServer { _ in redirect(to: location) })
        defer { server.stop() }
        let harness = try #require(NetworkHarness(fetchView("\(server.base)/go", expecting: "cannotConnectToHost"), policy: loopbackPolicy([server]), transport: nil))
        await harness.runViewTasks()
        #expect(harness.session.takeOutput() == "true\n")
        #expect(harness.session.networkRefusals.map(\.reason) == [.redirectNotAllowed(location)])
        #expect(target.connections == 0)
        #expect(server.requests.count == 1)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: [(5, true), (6, false)])
    func aRedirectChainInsideThePolicyIsFollowedUpToTheLimit(hops: Int, succeeds: Bool) async throws {
        let server = try #require(LoopbackServer { request in
            let remaining = Int(request.path.split(separator: "/").last ?? "") ?? 0
            return remaining == 0 ? jsonReply("done") : redirect(to: "/hop/\(remaining - 1)")
        })
        defer { server.stop() }
        let harness = try #require(NetworkHarness(fetchView("\(server.base)/hop/\(hops)", expecting: "httpTooManyRedirects"), policy: loopbackPolicy([server]), transport: nil))
        await harness.runViewTasks()
        if succeeds {
            #expect(harness.shown == ["200 4"], "\(harness.session.takeOutput())")
            #expect(server.requests.count == hops + 1)
        } else {
            #expect(harness.session.takeOutput() == "true\n")
            #expect(server.requests.count == NetworkLimits().maximumRedirects + 1)
        }
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aResponseThatNeverArrivesTimesOut() async throws {
        let server = try #require(LoopbackServer { _ in .hang })
        defer { server.stop() }
        var limits = NetworkLimits()
        limits.timeout = .milliseconds(500)
        let harness = try #require(NetworkHarness(fetchView("\(server.base)/wait", expecting: "timedOut"), policy: loopbackPolicy([server], limits: limits), transport: nil))
        let start = ContinuousClock.now
        await harness.runViewTasks()
        #expect(harness.session.takeOutput() == "true\n")
        #expect(ContinuousClock.now - start < .seconds(5))
        await waitFor { server.hangsClosedByPeer == 1 }
        #expect(server.hangsClosedByPeer == 1)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func cancellingTheTaskClosesTheConnection() async throws {
        let server = try #require(LoopbackServer { _ in .hang })
        defer { server.stop() }
        let harness = try #require(NetworkHarness(fetchView("\(server.base)/wait"), policy: loopbackPolicy([server]), transport: nil))
        let tokens = await harness.startViewTasks()
        await waitFor { server.requests.count == 1 }
        #expect(server.hangsClosedByPeer == 0)
        _ = await harness.session.handle([.cancelTask(token: tokens[0])])
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(harness.session.takeOutput() == "true\n")
        await waitFor { server.hangsClosedByPeer == 1 }
        #expect(server.hangsClosedByPeer == 1, "the connection stayed open after the task was cancelled")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func noCookieOrCredentialIsStoredOrAdded() async throws {
        let server = try #require(LoopbackServer { request in
            request.path == "/login"
                ? .respond(status: 200, headers: [("Set-Cookie", "session=secret; Path=/"), ("WWW-Authenticate", "Basic realm=\"x\"")], body: Data("ok".utf8))
                : jsonReply("ok")
        })
        defer { server.stop() }
        let harness = try #require(NetworkHarness("""
        struct ContentView: View {
            @State private var status = "loading"

            var body: some View {
                Text(status)
                    .task {
                        do {
                            _ = try await URLSession.shared.data(from: URL(string: "\(server.base)/login")!)
                            var request = URLRequest(url: URL(string: "\(server.base)/check")!)
                            request.setValue("yes", forHTTPHeaderField: "X-Program")
                            _ = try await URLSession.shared.data(for: request)
                            status = "done"
                        } catch {
                            status = "failed"
                        }
                    }
            }
        }
        """, policy: loopbackPolicy([server]), transport: nil))
        await harness.runViewTasks()
        #expect(harness.shown == ["done"])
        let requests = server.requests
        #expect(requests.map(\.path) == ["/login", "/check"])
        for request in requests {
            #expect(request.header("Cookie") == nil)
            #expect(request.header("Authorization") == nil)
            #expect(request.header("Proxy-Authorization") == nil)
        }
        #expect(requests.last?.header("X-Program") == "yes")
        let added = Set(requests.flatMap { $0.headers.map { $0.name.lowercased() } }).subtracting(["x-program"])
        #expect(added.isSubset(of: ["host", "accept", "accept-language", "accept-encoding", "user-agent", "connection", "cache-control", "priority"]), "\(added.sorted())")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func theConcurrencyAndRateCapsHoldWithRealRequests() async throws {
        let server = try #require(LoopbackServer { request in
            switch request.path {
            case "/hang": .hang
            case "/drop": .dropConnection
            default: .respondAfter(.milliseconds(300), status: 200, body: Data("[]".utf8))
            }
        })
        defer { server.stop() }
        var limits = NetworkLimits()
        limits.maximumRequestsPerMinute = 30
        let harness = try #require(NetworkHarness("""
        struct ContentView: View {
            @State private var jobs: [Task<Void, Never>] = []
            @State private var finished = 0
            @State private var failed = 0

            func start(_ path: String, count: Int) {
                for _ in 0..<count {
                    jobs.append(Task {
                        do {
                            _ = try await URLSession.shared.data(from: URL(string: "\(server.base)/" + path)!)
                            finished += 1
                        } catch {
                            failed += 1
                        }
                    })
                }
            }

            var body: some View {
                VStack {
                    Text("\\(finished) \\(failed)")
                    Button("Slow") { start("slow", count: 10) }
                    Button("Hang") { start("hang", count: 6) }
                    Button("Drop") { start("drop", count: 6) }
                    Button("Cancel") {
                        for job in jobs { job.cancel() }
                        jobs = []
                    }
                }
            }
        }
        """, policy: loopbackPolicy([server], limits: limits), transport: nil))
        await harness.press("Slow")
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(harness.shown.first == "10 0")
        #expect(server.largestConcurrency == 6)
        await harness.press("Hang")
        await waitFor { server.activeRequests == 6 }
        await harness.press("Cancel")
        await harness.settle { harness.session.liveTaskCount == 0 }
        await waitFor { server.hangsClosedByPeer == 6 }
        #expect(server.hangsClosedByPeer == 6)
        await harness.press("Drop")
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(harness.shown.first == "10 12")
        server.resetConcurrency()
        await harness.press("Slow")
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(server.largestConcurrency == 6, "requests that were cancelled or failed still count as in flight")
        #expect(harness.shown.first == "18 14")
        #expect(harness.session.networkRefusals.map(\.reason) == [.tooManyRequests, .tooManyRequests])
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func theRateCapCountsEachRequestOnce() async throws {
        let server = try #require(LoopbackServer { _ in .respondAfter(.milliseconds(200), status: 200, body: Data("[]".utf8)) })
        defer { server.stop() }
        var limits = NetworkLimits()
        limits.maximumRequestsPerMinute = 8
        let harness = try #require(NetworkHarness("""
        struct ContentView: View {
            @State private var finished = 0
            @State private var failed = 0

            var body: some View {
                Button("Load \\(finished) \\(failed)") {
                    for _ in 0..<10 {
                        Task {
                            do {
                                _ = try await URLSession.shared.data(from: URL(string: "\(server.base)/slow")!)
                                finished += 1
                            } catch {
                                failed += 1
                            }
                        }
                    }
                }
            }
        }
        """, policy: loopbackPolicy([server], limits: limits), transport: nil))
        await harness.press()
        await harness.settle { harness.session.liveTaskCount == 0 }
        #expect(server.requests.count == 8)
        #expect(harness.session.networkRefusals.map(\.reason) == [.tooManyRequests, .tooManyRequests])
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aSlowAndAFiveMegabyteResponseLeaveTheMainThreadFree() async throws {
        let item = "{\"id\": 12345, \"title\": \"" + String(repeating: "A story about something. ", count: 8) + "\"},"
        let count = 4_900_000 / item.utf8.count
        let large = "[" + String(repeating: item, count: count) + "{\"id\": 1, \"title\": \"x\"}]"
        let server = try #require(LoopbackServer { request in
            request.path == "/large" ? jsonReply(large) : .respondAfter(.milliseconds(500), status: 200, body: Data("[]".utf8))
        })
        defer { server.stop() }
        let harness = try #require(NetworkHarness("""
        struct ContentView: View {
            @State private var counts: [Int] = []

            var body: some View {
                Text("\\(counts)")
                    .task {
                        for path in ["slow", "large"] {
                            do {
                                let (data, _) = try await URLSession.shared.data(from: URL(string: "\(server.base)/" + path)!)
                                let posts = try JSONDecoder().decode([Post].self, from: data)
                                counts.append(posts.count)
                            } catch {
                                counts.append(-1)
                            }
                        }
                    }
            }
        }
        """, policy: loopbackPolicy([server]), transport: nil))
        let gap = await longestMainThreadGap {
            await harness.runViewTasks()
        }
        #expect(harness.shown.contains("[0, \(count + 1)]"))
        #expect(gap < longGapLimit, "the main thread stalled for \(gap)")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func closingWhileAResponseDecodesReleasesEverything() async throws {
        let item = "{\"id\": 12345, \"title\": \"A story about something\"},"
        let large = "[" + String(repeating: item, count: 4_900_000 / item.utf8.count) + "{\"id\": 1, \"title\": \"x\"}]"
        let server = try #require(LoopbackServer { _ in jsonReply(large) })
        defer { server.stop() }
        let harness = try #require(NetworkHarness("""
        struct ContentView: View {
            @State private var count = 0

            var body: some View {
                Text("\\(count)")
                    .task {
                        do {
                            let (data, _) = try await URLSession.shared.data(from: URL(string: "\(server.base)/large")!)
                            count = try JSONDecoder().decode([Post].self, from: data).count
                        } catch {
                            count = -1
                        }
                    }
            }
        }
        """, policy: loopbackPolicy([server]), transport: nil))
        let settled = Task { @MainActor in await harness.runViewTasks() }
        await waitFor { server.requests.count == 1 }
        try await Task.sleep(for: .milliseconds(150))
        _ = harness.session.close()
        await settled.value
        await waitFor { harness.session.liveObjects == 0 }
        #expect(harness.session.liveObjects == 0)
        #expect(harness.session.failure == nil)
    }

    @Test func aPasswordChallengeReturnsTheResponseAsSwiftDoes() async throws {
        let server = try #require(LoopbackServer { _ in
            .respond(status: 401, headers: [("WWW-Authenticate", "Basic realm=\"private\"")], body: Data("no".utf8))
        })
        defer { server.stop() }
        let harness = try #require(NetworkHarness(fetchView("\(server.base)/private"), policy: loopbackPolicy([server]), transport: nil))
        await harness.runViewTasks()
        #expect(harness.shown == ["401 2"], "\(harness.session.takeOutput())")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func requestsDoNotCarryTheHostAppsIdentity() async throws {
        let server = try #require(LoopbackServer { _ in jsonReply("ok") })
        defer { server.stop() }
        let harness = try #require(NetworkHarness("""
        struct ContentView: View {
            @State private var status = "loading"

            var body: some View {
                Text(status)
                    .task {
                        _ = try? await URLSession.shared.data(from: URL(string: "\(server.base)/plain")!)
                        var request = URLRequest(url: URL(string: "\(server.base)/own")!)
                        request.setValue("Program/1", forHTTPHeaderField: "User-Agent")
                        request.setValue("pt", forHTTPHeaderField: "Accept-Language")
                        _ = try? await URLSession.shared.data(for: request)
                        status = "done"
                    }
            }
        }
        """, policy: loopbackPolicy([server]), transport: nil))
        await harness.runViewTasks()
        let requests = server.requests
        try #require(requests.count == 2)
        #expect(requests[0].header("User-Agent") == programUserAgent)
        #expect(requests[0].header("Accept-Language") == programAcceptLanguage)
        #expect(requests[1].header("User-Agent") == "Program/1")
        #expect(requests[1].header("Accept-Language") == "pt")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}
