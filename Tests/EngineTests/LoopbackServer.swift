import Darwin
import Foundation

struct LoopbackRequest: Sendable {
    let method: String
    let path: String
    let headers: [(name: String, value: String)]

    func header(_ name: String) -> String? {
        headers.first { $0.name.caseInsensitiveCompare(name) == .orderedSame }?.value
    }
}

enum LoopbackReply: Sendable {
    case respond(status: Int, headers: [(String, String)], body: Data)
    case respondAfter(Duration, status: Int, body: Data)
    case streamForever(chunk: Int)
    case hang
    case dropConnection
}

final class LoopbackServer: @unchecked Sendable {
    private let lock = NSLock()
    private let listener: Int32
    let port: Int
    private let reply: @Sendable (LoopbackRequest) -> LoopbackReply
    private var acceptedConnections = 0
    private var receivedRequests: [LoopbackRequest] = []
    private var closedHangs = 0
    private var open = 0
    private var sentBytes = 0
    private var finishedStreams = 0
    private var stopped = false
    private var active = 0
    private var mostActive = 0

    init?(reply: @escaping @Sendable (LoopbackRequest) -> LoopbackReply) {
        self.reply = reply
        let socket = Darwin.socket(AF_INET, SOCK_STREAM, 0)
        guard socket >= 0 else { return nil }
        var yes: Int32 = 1
        setsockopt(socket, SOL_SOCKET, SO_REUSEADDR, &yes, socklen_t(MemoryLayout<Int32>.size))
        var address = sockaddr_in()
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = 0
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        let bound = withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(socket, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
        }
        guard bound == 0, listen(socket, 64) == 0 else {
            close(socket)
            return nil
        }
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        let named = withUnsafeMutablePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { getsockname(socket, $0, &length) }
        }
        guard named == 0 else {
            close(socket)
            return nil
        }
        listener = socket
        port = Int(UInt16(bigEndian: address.sin_port))
        let thread = Thread { [self] in acceptLoop() }
        thread.start()
    }

    var origin: String { "127.0.0.1:\(port)" }
    var base: String { "http://127.0.0.1:\(port)" }

    var connections: Int { lock.withLock { acceptedConnections } }
    var requests: [LoopbackRequest] { lock.withLock { receivedRequests } }
    var hangsClosedByPeer: Int { lock.withLock { closedHangs } }
    var largestConcurrency: Int { lock.withLock { mostActive } }
    var activeRequests: Int { lock.withLock { active } }

    func resetConcurrency() {
        lock.withLock { mostActive = active }
    }
    var openConnections: Int { lock.withLock { open } }
    var bytesSent: Int { lock.withLock { sentBytes } }
    var endedStreams: Int { lock.withLock { finishedStreams } }

    func stop() {
        let wasRunning = lock.withLock { () -> Bool in
            defer { stopped = true }
            return !stopped
        }
        guard wasRunning else { return }
        shutdown(listener, SHUT_RDWR)
        close(listener)
    }

    deinit {
        stop()
    }

    private func acceptLoop() {
        while true {
            let connection = accept(listener, nil, nil)
            guard connection >= 0 else {
                if errno == EINTR { continue }
                return
            }
            var yes: Int32 = 1
            setsockopt(connection, SOL_SOCKET, SO_NOSIGPIPE, &yes, socklen_t(MemoryLayout<Int32>.size))
            lock.withLock {
                acceptedConnections += 1
                open += 1
            }
            let thread = Thread { [self] in serve(connection) }
            thread.start()
        }
    }

    private func serve(_ connection: Int32) {
        defer {
            close(connection)
            lock.withLock { open -= 1 }
        }
        while let request = readRequest(connection) {
            lock.withLock {
                receivedRequests.append(request)
                active += 1
                mostActive = max(mostActive, active)
            }
            let keepOpen = answer(reply(request), on: connection)
            lock.withLock { active -= 1 }
            guard keepOpen else { return }
        }
    }

    private func answer(_ reply: LoopbackReply, on connection: Int32) -> Bool {
        switch reply {
        case .respond(let status, let headers, let body):
            return send(response(status: status, headers: headers, body: body), on: connection)
        case .respondAfter(let delay, let status, let body):
            Thread.sleep(forTimeInterval: Double(delay.components.attoseconds) / 1e18 + Double(delay.components.seconds))
            return send(response(status: status, headers: [], body: body), on: connection)
        case .streamForever(let chunk):
            let head = "HTTP/1.1 200 OK\r\nContent-Type: application/octet-stream\r\nConnection: close\r\n\r\n"
            guard send(Data(head.utf8), on: connection) else { return false }
            let block = Data(repeating: UInt8(ascii: "a"), count: chunk)
            let deadline = ContinuousClock.now + .seconds(30)
            while ContinuousClock.now < deadline, send(block, on: connection) {}
            lock.withLock { finishedStreams += 1 }
            return false
        case .hang:
            waitForPeerClose(connection)
            return false
        case .dropConnection:
            return false
        }
    }

    private func response(status: Int, headers: [(String, String)], body: Data) -> Data {
        var head = "HTTP/1.1 \(status) \(status == 200 ? "OK" : "Status")\r\nContent-Length: \(body.count)\r\n"
        for (name, value) in headers {
            head += "\(name): \(value)\r\n"
        }
        head += "\r\n"
        return Data(head.utf8) + body
    }

    private func send(_ data: Data, on connection: Int32) -> Bool {
        var offset = 0
        while offset < data.count {
            let written = data.withUnsafeBytes { buffer in
                write(connection, buffer.baseAddress.map { $0 + offset }, data.count - offset)
            }
            if written <= 0 {
                if written < 0, errno == EINTR { continue }
                return false
            }
            offset += written
            lock.withLock { sentBytes += written }
        }
        return true
    }

    private func waitForPeerClose(_ connection: Int32) {
        var buffer = [UInt8](repeating: 0, count: 4096)
        let deadline = ContinuousClock.now + .seconds(30)
        while ContinuousClock.now < deadline {
            let count = read(connection, &buffer, buffer.count)
            if count == 0 || (count < 0 && errno != EINTR) {
                lock.withLock { closedHangs += 1 }
                return
            }
        }
    }

    private func readRequest(_ connection: Int32) -> LoopbackRequest? {
        var received = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        let terminator = Data("\r\n\r\n".utf8)
        while received.range(of: terminator) == nil {
            let count = read(connection, &buffer, buffer.count)
            if count <= 0 {
                if count < 0, errno == EINTR { continue }
                return nil
            }
            received.append(contentsOf: buffer[0..<count])
            guard received.count < 65_536 else { return nil }
        }
        guard let end = received.range(of: terminator), let text = String(data: received[..<end.lowerBound], encoding: .utf8) else { return nil }
        let lines = text.components(separatedBy: "\r\n")
        let parts = lines.first?.split(separator: " ") ?? []
        guard parts.count >= 2 else { return nil }
        let headers = lines.dropFirst().compactMap { line -> (name: String, value: String)? in
            guard let colon = line.firstIndex(of: ":") else { return nil }
            return (String(line[..<colon]), line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces))
        }
        return LoopbackRequest(method: String(parts[0]), path: String(parts[1]), headers: headers)
    }
}
