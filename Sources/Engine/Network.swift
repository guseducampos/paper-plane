import EngineVM
import Foundation

public struct NetworkLimits: Sendable, Equatable {
    public var maximumResponseBytes = 5_000_000
    public var maximumRequestBodyBytes = 1_000_000
    public var timeout: Duration = .seconds(15)
    public var maximumConcurrentRequests = 6
    public var maximumRequestsPerMinute = 60

    public init() {}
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

public struct NetworkWarning: Sendable, Equatable {
    public let url: String
    public let host: String?
    public let line: Int
    public let column: Int
    public let reason: NetworkRefusalReason
}

private let hostOwnedHeaders: Set<String> = [
    "host", "cookie", "cookie2", "set-cookie", "connection", "content-length", "keep-alive", "transfer-encoding", "upgrade", "te", "trailer",
    "expect",
]
private let allowedMethods: Set<String> = ["GET", "POST", "PUT", "PATCH", "DELETE", "HEAD"]
private let loopbackHosts: Set<String> = ["127.0.0.1", "::1", "localhost"]

public struct NetworkPolicy: Sendable, Equatable {
    public let allowedHosts: [String]
    public var limits: NetworkLimits
    public let allowsHTTPToLoopback: Bool

    public static let none = NetworkPolicy(allowedHosts: [])

    public init(allowedHosts: [String], limits: NetworkLimits = NetworkLimits(), allowsHTTPToLoopback: Bool = false) {
        self.allowedHosts = allowedHosts.compactMap { normalizedPattern($0) }
        self.limits = limits
        self.allowsHTTPToLoopback = allowsHTTPToLoopback
    }

    public func refusal(for text: String) -> NetworkRefusalReason? {
        guard !allowedHosts.isEmpty || allowsHTTPToLoopback else { return .noNetworkGranted }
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
        if scheme == "http", allowsHTTPToLoopback, loopbackHosts.contains(host) {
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
            if hostOwnedHeaders.contains(name) || name.hasPrefix("proxy-") || name.hasPrefix("sec-") {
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
        let allowsRedirect: @Sendable (URL) -> Bool
        let completion: @Sendable (NetworkResponse) -> Void
        var body = Data()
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
        configuration.timeoutIntervalForRequest = Double(limits.timeout.components.seconds)
        configuration.timeoutIntervalForResource = Double(limits.timeout.components.seconds)
        configuration.httpMaximumConnectionsPerHost = limits.maximumConcurrentRequests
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
        made.timeoutInterval = Double(limits.timeout.components.seconds)
        made.httpBody = request.body
        for header in request.headers {
            made.setValue(header.value, forHTTPHeaderField: header.name)
        }
        guard let session else {
            completion(.failure(.cancelled))
            return NoCancellation()
        }
        let task = session.dataTask(with: made)
        lock.withLock {
            transfers[task.taskIdentifier] = Transfer(limit: limits.maximumResponseBytes, allowsRedirect: allowsRedirect, completion: completion)
        }
        task.resume()
        return TaskCancellation(task)
    }

    public func invalidate() {
        session?.invalidateAndCancel()
        session = nil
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
        let allows = lock.withLock { transfers[task.taskIdentifier]?.allowsRedirect }
        guard let target = request.url, let allows, allows(target) else {
            completionHandler(nil)
            task.cancel()
            finish(task, request.url.map { .redirectRefused($0) } ?? .failure(.badURL))
            return
        }
        completionHandler(request)
    }

    public func urlSession(
        _ session: URLSession, task: URLSessionTask, didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        let isServerTrust = challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust
        completionHandler(isServerTrust ? .performDefaultHandling : .cancelAuthenticationChallenge, nil)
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

func sendAndWait(_ record: NetworkRequestRecord, access: NetworkAccess, refusals: inout [NetworkRefusal]) -> NetworkResult {
    let policy = access.policy
    if let reason = policy.refusal(for: record) {
        refusals.append(NetworkRefusal(url: record.url, host: policy.host(of: record.url), reason: reason))
        return .failure(refusedRequestCode)
    }
    guard let transport = access.transport, let request = networkRequest(from: record) else {
        return .failure(refusedRequestCode)
    }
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
    if done.wait(timeout: .now() + .seconds(Int(policy.limits.timeout.components.seconds) + 5)) == .timedOut {
        cancellation.cancel()
        return .failure(.timedOut)
    }
    for url in redirects.urls {
        refusals.append(NetworkRefusal(url: url.absoluteString, host: policy.host(of: url.absoluteString), reason: .redirectNotAllowed(url.absoluteString)))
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
