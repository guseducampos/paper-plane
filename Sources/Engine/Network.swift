import EngineVM
import Foundation

public struct NetworkLimits: Sendable, Equatable {
    public var maximumResponseBytes = 5_000_000
    public var maximumRequestBodyBytes = 1_000_000
    public var timeout: Duration = .seconds(15)
    public var maximumConcurrentRequests = 6
    public var maximumRequestsPerMinute = 60
    public var maximumRedirects = 5
    public var maximumDecodedImageBytes = 64 << 20

    public init() {}

    var timeoutSeconds: Double {
        max(Double(timeout.components.seconds) + Double(timeout.components.attoseconds) / 1e18, 0.001)
    }
}

public enum NetworkRefusalReason: Sendable, Equatable {
    case noNetworkGranted
    case invalidURL
    case schemeNotAllowed(String)
    case userInfoNotAllowed
    case hostNotAllowed(String)
    case methodNotAllowed(String)
    case headerNotAllowed(String)
    case bodyTooLarge(Int)
    case tooManyRequests
    case redirectNotAllowed(String)
}

public struct NetworkRefusal: Sendable, Equatable {
    public let url: String
    public let host: String?
    public let reason: NetworkRefusalReason
}

public let maximumRecordedRefusals = 100
private let maximumRecordedURLBytes = 1_024
public let programUserAgent = "PaperPlane"
public let programAcceptLanguage = "en"

struct NetworkLedger {
    private(set) var refusals: [NetworkRefusal] = []
    private(set) var refusedCount = 0
    private var admitted: [ContinuousClock.Instant] = []
    var transportTimedOut = false

    mutating func admit(_ record: NetworkRequestRecord, policy: NetworkPolicy, at now: ContinuousClock.Instant = .now) -> NetworkRefusal? {
        let limit = policy.limits.maximumRequestsPerMinute
        admitted.removeAll { now - $0 > .seconds(60) }
        let reason = policy.refusal(for: record) ?? (admitted.count >= limit ? .tooManyRequests : nil)
        admitted.append(now)
        if admitted.count > limit {
            admitted.removeFirst(admitted.count - max(limit, 0))
        }
        return reason.map { refuse(record.url, $0, policy: policy) }
    }

    @discardableResult
    mutating func refuse(_ url: String, _ reason: NetworkRefusalReason, policy: NetworkPolicy) -> NetworkRefusal {
        let refusal = NetworkRefusal(url: truncated(url), host: policy.host(of: url).map(truncated), reason: truncatedReason(reason))
        refusedCount += 1
        if refusals.count < maximumRecordedRefusals {
            refusals.append(refusal)
        }
        return refusal
    }

    private func truncated(_ text: String) -> String {
        guard text.utf8.count > maximumRecordedURLBytes else { return text }
        return String(decoding: text.utf8.prefix(maximumRecordedURLBytes - 3), as: UTF8.self).trimmingCharacters(in: CharacterSet(charactersIn: "\u{FFFD}")) + "..."
    }

    private func truncatedReason(_ reason: NetworkRefusalReason) -> NetworkRefusalReason {
        switch reason {
        case .hostNotAllowed(let host): .hostNotAllowed(truncated(host))
        case .redirectNotAllowed(let url): .redirectNotAllowed(truncated(url))
        case .headerNotAllowed(let name): .headerNotAllowed(truncated(name))
        case .methodNotAllowed(let method): .methodNotAllowed(truncated(method))
        case .schemeNotAllowed(let scheme): .schemeNotAllowed(truncated(scheme))
        default: reason
        }
    }
}

public struct NetworkWarning: Sendable, Equatable {
    public let url: String
    public let host: String?
    public let file: String?
    public let line: Int
    public let column: Int
    public let reason: NetworkRefusalReason

    public init(url: String, host: String?, file: String? = nil, line: Int, column: Int, reason: NetworkRefusalReason) {
        self.url = url
        self.host = host
        self.file = file
        self.line = line
        self.column = column
        self.reason = reason
    }
}

private let hostOwnedHeaders: Set<String> = [
    "host", "cookie", "cookie2", "set-cookie", "connection", "content-length", "keep-alive", "transfer-encoding", "upgrade", "te", "trailer",
    "expect",
]
private let allowedMethods: Set<String> = ["GET", "POST", "PUT", "PATCH", "DELETE", "HEAD"]
private let loopbackHosts: Set<String> = ["127.0.0.1", "::1", "localhost"]

public struct LoopbackOrigin: Sendable, Equatable {
    public let host: String
    public let port: Int

    public init?(host: String, port: Int) {
        guard let normalized = normalizedHost(host), loopbackHosts.contains(normalized), (1...65_535).contains(port) else { return nil }
        self.host = normalized
        self.port = port
    }
}

public struct NetworkPolicy: Sendable, Equatable {
    public let allowedHosts: [String]
    public var limits: NetworkLimits
    public let httpLoopbackOrigins: [LoopbackOrigin]

    public static let none = NetworkPolicy(allowedHosts: [])

    public init(allowedHosts: [String], limits: NetworkLimits = NetworkLimits(), httpLoopbackOrigins: [LoopbackOrigin] = []) {
        self.allowedHosts = allowedHosts.compactMap { normalizedPattern($0) }
        self.limits = limits
        self.httpLoopbackOrigins = httpLoopbackOrigins
    }

    public func refusal(for text: String) -> NetworkRefusalReason? {
        guard !allowedHosts.isEmpty || !httpLoopbackOrigins.isEmpty else { return .noNetworkGranted }
        guard let components = URLComponents(string: text), let url = URL(string: text), let scheme = components.scheme?.lowercased() else {
            return .invalidURL
        }
        guard components.user == nil, components.password == nil, components.percentEncodedUser == nil, components.percentEncodedPassword == nil else {
            return .userInfoNotAllowed
        }
        guard let encodedHost = components.percentEncodedHost, !encodedHost.contains("%"), let rawHost = components.host,
              let host = normalizedHost(rawHost), url.host.flatMap(normalizedHost) == host else {
            return .invalidURL
        }
        if scheme == "http", let port = components.port, httpLoopbackOrigins.contains(where: { $0.host == host && $0.port == port }) {
            return nil
        }
        guard scheme == "https" else { return .schemeNotAllowed(scheme) }
        return allows(host) ? nil : .hostNotAllowed(host)
    }

    public func refusal(for request: NetworkRequestRecord) -> NetworkRefusalReason? {
        if let reason = refusal(for: request.url) { return reason }
        guard allowedMethods.contains(request.method.uppercased()) else { return .methodNotAllowed(request.method) }
        for header in request.headers {
            let name = header.name.lowercased()
            if !isHeaderToken(header.name) || header.value.utf8.contains(where: { $0 == 13 || $0 == 10 || $0 == 0 })
                || hostOwnedHeaders.contains(name) || name.hasPrefix("proxy-") || name.hasPrefix("sec-") {
                return .headerNotAllowed(header.name)
            }
        }
        if let body = request.body, body.count > limits.maximumRequestBodyBytes {
            return .bodyTooLarge(body.count)
        }
        return nil
    }

    public func host(of text: String) -> String? {
        URLComponents(string: text)?.host.flatMap(normalizedHost)
    }

    private func allows(_ host: String) -> Bool {
        allowedHosts.contains { pattern in
            if pattern.hasPrefix("*.") {
                let suffix = String(pattern.dropFirst(1))
                return host.hasSuffix(suffix) && host.count > suffix.count && !isAddressLiteral(host)
            }
            return pattern == host
        }
    }
}

private let headerTokenSymbols = Set("!#$%&'*+-.^_`|~".utf8)

private func isHeaderToken(_ name: String) -> Bool {
    !name.isEmpty && name.utf8.allSatisfy { byte in
        (48...57).contains(byte) || (65...90).contains(byte) || (97...122).contains(byte) || headerTokenSymbols.contains(byte)
    }
}

private func normalizedHost(_ host: String) -> String? {
    var text = host.lowercased()
    if text.hasPrefix("[") && text.hasSuffix("]") {
        text = String(text.dropFirst().dropLast())
    }
    while text.hasSuffix(".") {
        text.removeLast()
    }
    guard !text.isEmpty, text.unicodeScalars.allSatisfy({ $0.isASCII && $0.value > 32 && $0 != "/" && $0 != "@" && $0 != "\\" }) else {
        return nil
    }
    return text
}

private func normalizedPattern(_ pattern: String) -> String? {
    if pattern.hasPrefix("*.") {
        return normalizedHost(String(pattern.dropFirst(2))).map { "*." + $0 }
    }
    return normalizedHost(pattern)
}

private func isAddressLiteral(_ host: String) -> Bool {
    if host.contains(":") { return true }
    guard let last = host.split(separator: ".").last else { return true }
    return last.allSatisfy(\.isNumber) || last.hasPrefix("0x")
}

public struct NetworkRequest: Sendable {
    public let url: URL
    public let method: String
    public let headers: [(name: String, value: String)]
    public let body: Data?
}

public enum NetworkResponse: Sendable {
    case success(status: Int, body: Data, url: URL)
    case failure(URLError.Code)
    case redirectRefused(URL)
}

public protocol NetworkCancellable: Sendable {
    func cancel()
}

public protocol NetworkTransport: AnyObject, Sendable {
    func send(
        _ request: NetworkRequest,
        limits: NetworkLimits,
        allowsRedirect: @escaping @Sendable (URL) -> Bool,
        completion: @escaping @Sendable (NetworkResponse) -> Void
    ) -> any NetworkCancellable
    func invalidate()
}

public struct NetworkAccess: Sendable {
    public let policy: NetworkPolicy
    public let transport: (any NetworkTransport)?

    public static let none = NetworkAccess(policy: .none, transport: nil)

    public init(policy: NetworkPolicy, transport: (any NetworkTransport)? = nil) {
        self.policy = policy
        self.transport = transport
    }
}

private final class TaskCancellation: NetworkCancellable, @unchecked Sendable {
    private let task: URLSessionTask

    init(_ task: URLSessionTask) {
        self.task = task
    }

    func cancel() {
        task.cancel()
    }
}

public final class URLSessionTransport: NSObject, NetworkTransport, URLSessionDataDelegate, @unchecked Sendable {
    private struct Transfer {
        let limit: Int
        let redirectLimit: Int
        let allowsRedirect: @Sendable (URL) -> Bool
        let completion: @Sendable (NetworkResponse) -> Void
        var body = Data()
        var redirects = 0
    }

    private let lock = NSLock()
    private var transfers: [Int: Transfer] = [:]
    private var session: URLSession?

    public init(limits: NetworkLimits = NetworkLimits()) {
        super.init()
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        configuration.connectionProxyDictionary = [:]
        configuration.timeoutIntervalForRequest = limits.timeoutSeconds
        configuration.timeoutIntervalForResource = limits.timeoutSeconds
        configuration.httpMaximumConnectionsPerHost = limits.maximumConcurrentRequests
        configuration.httpAdditionalHeaders = ["User-Agent": programUserAgent, "Accept-Language": programAcceptLanguage]
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1
        session = URLSession(configuration: configuration, delegate: self, delegateQueue: queue)
    }

    public func send(
        _ request: NetworkRequest,
        limits: NetworkLimits,
        allowsRedirect: @escaping @Sendable (URL) -> Bool,
        completion: @escaping @Sendable (NetworkResponse) -> Void
    ) -> any NetworkCancellable {
        var made = URLRequest(url: request.url)
        made.httpMethod = request.method
        made.httpShouldHandleCookies = false
        made.timeoutInterval = limits.timeoutSeconds
        made.httpBody = request.body
        for header in request.headers {
            made.setValue(header.value, forHTTPHeaderField: header.name)
        }
        guard let session = lock.withLock({ session }) else {
            completion(.failure(.cancelled))
            return NoCancellation()
        }
        let task = session.dataTask(with: made)
        lock.withLock {
            transfers[task.taskIdentifier] = Transfer(
                limit: limits.maximumResponseBytes, redirectLimit: limits.maximumRedirects, allowsRedirect: allowsRedirect, completion: completion
            )
        }
        task.resume()
        return TaskCancellation(task)
    }

    public func invalidate() {
        let taken = lock.withLock { () -> URLSession? in
            defer { session = nil }
            return session
        }
        taken?.invalidateAndCancel()
    }

    private func finish(_ task: URLSessionTask, _ response: NetworkResponse) {
        let transfer = lock.withLock { transfers.removeValue(forKey: task.taskIdentifier) }
        transfer?.completion(response)
    }

    public func urlSession(
        _ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse,
        completionHandler: @escaping @Sendable (URLSession.ResponseDisposition) -> Void
    ) {
        let limit = lock.withLock { transfers[dataTask.taskIdentifier]?.limit } ?? 0
        if response.expectedContentLength > Int64(limit) {
            completionHandler(.cancel)
            finish(dataTask, .failure(.dataLengthExceedsMaximum))
            return
        }
        completionHandler(.allow)
    }

    public func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        let exceeded = lock.withLock { () -> Bool in
            guard var transfer = transfers[dataTask.taskIdentifier] else { return false }
            guard transfer.body.count + data.count <= transfer.limit else { return true }
            transfer.body.append(data)
            transfers[dataTask.taskIdentifier] = transfer
            return false
        }
        if exceeded {
            dataTask.cancel()
            finish(dataTask, .failure(.dataLengthExceedsMaximum))
        }
    }

    public func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
        completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        let check = lock.withLock { () -> (allows: @Sendable (URL) -> Bool, withinLimit: Bool)? in
            guard var transfer = transfers[task.taskIdentifier] else { return nil }
            transfer.redirects += 1
            transfers[task.taskIdentifier] = transfer
            return (transfer.allowsRedirect, transfer.redirects <= transfer.redirectLimit)
        }
        guard let check, check.withinLimit else {
            refuseRedirect(task, completionHandler, .failure(.httpTooManyRedirects))
            return
        }
        guard let target = request.url, check.allows(target) else {
            refuseRedirect(task, completionHandler, request.url.map { .redirectRefused($0) } ?? .failure(.badURL))
            return
        }
        completionHandler(request)
    }

    private func refuseRedirect(_ task: URLSessionTask, _ completionHandler: @Sendable (URLRequest?) -> Void, _ response: NetworkResponse) {
        completionHandler(nil)
        task.cancel()
        finish(task, response)
    }

    public func urlSession(
        _ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        switch challenge.protectionSpace.authenticationMethod {
        case NSURLAuthenticationMethodServerTrust:
            completionHandler(.performDefaultHandling, nil)
        case NSURLAuthenticationMethodHTTPBasic, NSURLAuthenticationMethodHTTPDigest, NSURLAuthenticationMethodDefault:
            completionHandler(.rejectProtectionSpace, nil)
        default:
            completionHandler(.cancelAuthenticationChallenge, nil)
        }
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        if let error {
            finish(task, .failure((error as? URLError)?.code ?? .unknown))
            return
        }
        let status = (task.response as? HTTPURLResponse)?.statusCode ?? 0
        let finalURL = task.response?.url ?? task.originalRequest?.url ?? URL(fileURLWithPath: "/")
        let body = lock.withLock { transfers[task.taskIdentifier]?.body } ?? Data()
        finish(task, .success(status: status, body: body, url: finalURL))
    }
}

private struct NoCancellation: NetworkCancellable {
    func cancel() {}
}

let refusedRequestCode = URLError.Code.cannotConnectToHost

func networkRequest(from record: NetworkRequestRecord) -> NetworkRequest? {
    guard let url = URL(string: record.url) else { return nil }
    return NetworkRequest(url: url, method: record.method.uppercased(), headers: record.headers, body: record.body)
}

func networkResult(of response: NetworkResponse) -> NetworkResult {
    switch response {
    case .success(let status, let body, let url): .success(status: status, body: body, url: url.absoluteString)
    case .failure(let code): .failure(code)
    case .redirectRefused: .failure(refusedRequestCode)
    }
}

final class BlockingResult: @unchecked Sendable {
    var response: NetworkResponse = .failure(.timedOut)
}

func sendAndWait(_ record: NetworkRequestRecord, access: NetworkAccess, ledger: inout NetworkLedger, at now: ContinuousClock.Instant) -> NetworkResult {
    let policy = access.policy
    if ledger.admit(record, policy: policy, at: now) != nil {
        return .failure(refusedRequestCode)
    }
    guard let transport = access.transport, let request = networkRequest(from: record) else {
        return .failure(refusedRequestCode)
    }
    guard !ledger.transportTimedOut else { return .failure(.timedOut) }
    let box = BlockingResult()
    let done = DispatchSemaphore(value: 0)
    let redirects = RedirectLog()
    let cancellation = transport.send(request, limits: policy.limits, allowsRedirect: { url in
        let allowed = policy.refusal(for: url.absoluteString) == nil
        if !allowed { redirects.record(url) }
        return allowed
    }) { response in
        box.response = response
        done.signal()
    }
    if done.wait(timeout: .now() + policy.limits.timeoutSeconds + 5) == .timedOut {
        cancellation.cancel()
        ledger.transportTimedOut = true
        return .failure(.timedOut)
    }
    for url in redirects.urls {
        ledger.refuse(url.absoluteString, .redirectNotAllowed(url.absoluteString), policy: policy)
    }
    return networkResult(of: box.response)
}

final class RedirectLog: @unchecked Sendable {
    private let lock = NSLock()
    private var recorded: [URL] = []

    func record(_ url: URL) {
        lock.withLock { recorded.append(url) }
    }

    var urls: [URL] {
        lock.withLock { recorded }
    }
}
