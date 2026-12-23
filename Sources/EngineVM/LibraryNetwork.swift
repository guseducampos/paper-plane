import EngineBytecode
import Foundation

public struct NetworkRequestRecord: Sendable, Equatable {
    public let id: Int
    public let url: String
    public let method: String
    public let headers: [(name: String, value: String)]
    public let body: Data?

    public init(id: Int, url: String, method: String, headers: [(name: String, value: String)], body: Data?) {
        self.id = id
        self.url = url
        self.method = method
        self.headers = headers
        self.body = body
    }

    public static func == (left: NetworkRequestRecord, right: NetworkRequestRecord) -> Bool {
        left.id == right.id && left.url == right.url && left.method == right.method && left.body == right.body
            && left.headers.map(\.name) == right.headers.map(\.name) && left.headers.map(\.value) == right.headers.map(\.value)
    }
}

public enum NetworkResult: Sendable, Equatable {
    case success(status: Int, bytes: [Int], url: String)
    case failure(URLError.Code)

    public static func success(status: Int, body: Data, url: String) -> NetworkResult {
        .success(status: status, bytes: body.map(Int.init), url: url)
    }
}

public enum LocationFailureCode: Int, Sendable, Equatable {
    case denied = 1
    case unavailable = 2
}

public enum LocationResult: Sendable, Equatable {
    case fix(latitude: Double, longitude: Double, horizontalAccuracy: Double, secondsSinceReferenceDate: Double)
    case failure(LocationFailureCode)
}

public enum HostCapabilityFailureCode: Int, Sendable, Equatable {
    case denied = 1
    case unavailable = 2
}

public enum HostDataRequestKind: Int, Sendable, Equatable {
    case bytes = 0
    case text = 1
    case nextBytes = 2
}

public struct HostDataRequestRecord: Sendable, Equatable {
    public let id: Int
    public let key: String
    public let kind: HostDataRequestKind

    public init(id: Int, key: String, kind: HostDataRequestKind) {
        self.id = id
        self.key = key
        self.kind = kind
    }
}

public enum HostDataResult: Sendable, Equatable {
    case data(Data)
    case text(String)
    case failure(HostCapabilityFailureCode)
}

public enum HostActionKind: Sendable, Equatable {
    case prompt(String)
    case emit(name: String, payload: String)
    case copy(String)
    case call(name: String, payload: Data)
}

public struct HostActionRequestRecord: Sendable, Equatable {
    public let id: Int
    public let kind: HostActionKind

    public init(id: Int, kind: HostActionKind) {
        self.id = id
        self.kind = kind
    }
}

public enum HostActionResult: Sendable, Equatable {
    case ok
    case failure(HostCapabilityFailureCode)
}

private let cancelledLocationCode = 3
private let cancelledHostCode = 3

struct NetworkState {
    var pending: NetworkRequestRecord?
    var pendingLocation: Int?
    var locationResults: [Int: LocationResult] = [:]
    var locationAnswersAtOnce: [Int: LocationResult] = [:]
    var pendingHostData: HostDataRequestRecord?
    var hostDataResults: [Int: HostDataResult] = [:]
    var hostDataAnswersAtOnce: [Int: HostDataResult] = [:]
    var pendingHostAction: HostActionRequestRecord?
    var hostActionResults: [Int: HostActionResult] = [:]
    var hostActionAnswersAtOnce: [Int: HostActionResult] = [:]
    var nextID = 1
    var results: [Int: NetworkResult] = [:]
    var pendingDecode: Int?
    var decodeRequests: [Int: DecodingRequest] = [:]
    var decodeResults: [Int: DecodingTape] = [:]
    var tapeInProgress: (id: Int, built: TapeArrayInProgress)?
    var encodingSchemas: [String: EncodingSchema] = [:]
}

extension Machine {
    @inline(never)
    func takeSliceCharge(from budget: Int) -> Int {
        let charge = sliceCharge
        sliceCharge = 0
        let excess = charge &- (budget &- 1)
        if excess > 0 {
            stepsUsed += excess
        }
        return max(budget &- charge, 1)
    }

    func flushSliceCharge() {
        stepsUsed += sliceCharge
        sliceCharge = 0
    }

    public func takePendingRequest() -> NetworkRequestRecord? {
        defer { network.pending = nil }
        return network.pending
    }

    public func completeRequest(_ id: Int, with result: NetworkResult) {
        network.results[id] = result
    }

    public func discardRequest(_ id: Int) {
        network.results[id] = nil
    }

    public func takePendingLocationRequest() -> Int? {
        defer { network.pendingLocation = nil }
        return network.pendingLocation
    }

    public func completeLocationRequest(_ id: Int, with result: LocationResult) {
        network.locationResults[id] = result
    }

    public func answerLocationRequestAtOnce(_ id: Int, with result: LocationResult) {
        network.locationAnswersAtOnce[id] = result
    }

    public func discardLocationRequest(_ id: Int) {
        network.locationResults[id] = nil
        network.locationAnswersAtOnce[id] = nil
    }

    public func takePendingHostDataRequest() -> HostDataRequestRecord? {
        defer { network.pendingHostData = nil }
        return network.pendingHostData
    }

    public func completeHostDataRequest(_ id: Int, with result: HostDataResult) {
        network.hostDataResults[id] = result
    }

    public func answerHostDataRequestAtOnce(_ id: Int, with result: HostDataResult) {
        network.hostDataAnswersAtOnce[id] = result
    }

    public func discardHostDataRequest(_ id: Int) {
        network.hostDataResults[id] = nil
        network.hostDataAnswersAtOnce[id] = nil
    }

    public func takePendingHostActionRequest() -> HostActionRequestRecord? {
        defer { network.pendingHostAction = nil }
        return network.pendingHostAction
    }

    public func completeHostActionRequest(_ id: Int, with result: HostActionResult) {
        network.hostActionResults[id] = result
    }

    public func answerHostActionRequestAtOnce(_ id: Int, with result: HostActionResult) {
        network.hostActionAnswersAtOnce[id] = result
    }

    public func discardHostActionRequest(_ id: Int) {
        network.hostActionResults[id] = nil
        network.hostActionAnswersAtOnce[id] = nil
    }

    func performNetworkOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .urlParse:
            let text = registers.string(0)
            chargeWork(bytes: text.utf8.count)
            storeOptionalString(URL(string: text)?.absoluteString, registers: registers)
        case .urlHost:
            storeOptionalString(URL(string: registers.string(0))?.host, registers: registers)
        case .urlAppendingPath:
            let base = URL(string: registers.string(0))
            storeString(base?.appending(path: registers.string(1)).absoluteString ?? registers.string(0), into: registers.resultRefs)
        case .urlAppendingQueryItems:
            storeString(appendingQueryItems(registers), into: registers.resultRefs)
        case .urlHostEncoded:
            storeOptionalString(URL(string: registers.string(0))?.host(), registers: registers)
        case .urlAppendingPathComponent:
            let base = URL(string: registers.string(0))
            storeString(base?.appendingPathComponent(registers.string(1)).absoluteString ?? registers.string(0), into: registers.resultRefs)
        case .urlComponentsURL:
            guard let components = urlComponents(registers) else { return .invalidURLScheme }
            storeOptionalString(components.url?.absoluteString, registers: registers)
        case .urlComponentsString:
            guard let components = urlComponents(registers) else { return .invalidURLScheme }
            storeOptionalString(components.string, registers: registers)
        case .urlComponentsHost:
            guard let components = urlComponents(registers) else { return .invalidURLScheme }
            storeOptionalString(components.host, registers: registers)
        case .headerSet:
            storeStringArray(settingHeader(registers), into: registers.resultRefs)
        case .networkStart:
            return startRequest(registers)
        case .networkFinish:
            return finishRequest(registers)
        case .locationStart:
            let id = network.nextID
            network.nextID += 1
            network.pendingLocation = id
            registers.resultRaw[0] = id
        case .locationFinish:
            finishLocationRequest(registers)
        case .hostDataStart:
            let id = network.nextID
            network.nextID += 1
            let key = registers.string(0)
            let kind = HostDataRequestKind(rawValue: registers.raw[0]) ?? .bytes
            network.pendingHostData = HostDataRequestRecord(id: id, key: key, kind: kind)
            registers.resultRaw[0] = id
        case .hostDataFinish:
            return finishHostDataRequest(registers)
        case .hostActionStart:
            let id = network.nextID
            network.nextID += 1
            let tag = registers.raw[0]
            let first = registers.string(0)
            let second = registers.string(1)
            let kind: HostActionKind
            switch tag {
            case 0: kind = .prompt(first)
            case 1: kind = .emit(name: first, payload: second)
            default: kind = .copy(first)
            }
            network.pendingHostAction = HostActionRequestRecord(id: id, kind: kind)
            registers.resultRaw[0] = id
        case .hostActionFinish:
            finishHostActionRequest(registers)
        case .hostCallStart:
            let id = network.nextID
            network.nextID += 1
            let payload = bytes(of: registers.refs[1])
            chargeWork(bytes: payload.count)
            network.pendingHostAction = HostActionRequestRecord(id: id, kind: .call(name: registers.string(0), payload: payload))
            registers.resultRaw[0] = id
        case .urlErrorDescription:
            let index = registers.raw[0]
            let code = urlErrorCodes.indices.contains(index) ? urlErrorCodes[index].code : -1
            storeString(foundationErrorText(of: URLError(URLError.Code(rawValue: code))), into: registers.resultRefs)
        case .errorFallbackDescription:
            storeString(foundationFallbackText(domain: registers.string(0), code: registers.raw[0]), into: registers.resultRefs)
        case .refuseErrorText:
            return .unmatchedErrorText
        default:
            return nil
        }
        return nil
    }

    private func strings(of array: Ref) -> [String] {
        guard array != nil else { return [] }
        let object = arrayPointer(array)
        guard let refs = object.pointee.refs else { return [] }
        let stride = Int(object.pointee.refStride)
        return (0..<object.pointee.count).map { stringValue(refs[$0 * stride]) }
    }

    private func urlComponents(_ registers: LibraryRegisters) -> URLComponents? {
        var components = URLComponents()
        if registers.raw[0] != 0 {
            let scheme = registers.string(0)
            guard isValidURLScheme(scheme) else { return nil }
            components.scheme = scheme
        }
        components.host = registers.raw[1] != 0 ? registers.string(1) : nil
        components.path = registers.string(2)
        components.queryItems = registers.raw[2] != 0 ? queryItems(registers.refs[3]) : nil
        chargeWork(bytes: components.path.utf8.count + (components.queryItems?.count ?? 0) * 64)
        return components
    }

    private func queryItems(_ array: Ref) -> [URLQueryItem] {
        guard array != nil else { return [] }
        let object = arrayPointer(array)
        guard let raw = object.pointee.raw, let refs = object.pointee.refs else { return [] }
        let rawStride = Int(object.pointee.rawStride)
        let refStride = Int(object.pointee.refStride)
        return (0..<object.pointee.count).map { index in
            let name = stringValue(refs[index * refStride])
            let value = raw[index * rawStride] != 0 ? stringValue(refs[index * refStride + 1]) : nil
            return URLQueryItem(name: name, value: value)
        }
    }

    private func appendingQueryItems(_ registers: LibraryRegisters) -> String {
        let text = registers.string(0)
        guard let base = URL(string: text) else { return text }
        let items = queryItems(registers.refs[1])
        chargeWork(bytes: items.count * 64)
        return base.appending(queryItems: items).absoluteString
    }

    private func settingHeader(_ registers: LibraryRegisters) -> [String] {
        let flat = strings(of: registers.refs[0])
        let name = registers.string(1)
        var pairs = stride(from: 0, to: flat.count - 1, by: 2).map { (flat[$0], flat[$0 + 1]) }
        pairs.removeAll { $0.0.caseInsensitiveCompare(name) == .orderedSame }
        if registers.raw[0] != 0 {
            pairs.append((name, stringValue(registers.refs[2])))
        }
        return pairs.flatMap { [$0.0, $0.1] }
    }

    private func startRequest(_ registers: LibraryRegisters) -> TrapReason? {
        let url = registers.raw[0] != 0 ? registers.string(0) : ""
        let method = registers.raw[1] != 0 ? registers.string(1) : "GET"
        let body = registers.raw[2] != 0 ? bytes(of: registers.refs[2]) : nil
        let flat = strings(of: registers.refs[3])
        let headers = stride(from: 0, to: flat.count - 1, by: 2).map { (name: flat[$0], value: flat[$0 + 1]) }
        chargeWork(bytes: (body?.count ?? 0) + url.utf8.count)
        let id = network.nextID
        network.nextID += 1
        network.pending = NetworkRequestRecord(id: id, url: url, method: method, headers: headers, body: body)
        registers.resultRaw[0] = id
        return nil
    }

    private func finishLocationRequest(_ registers: LibraryRegisters) {
        let id = registers.raw[0]
        let cancelled = registers.raw[1] != 0
        if network.pendingLocation == id {
            network.pendingLocation = nil
        }
        for slot in 0..<5 {
            registers.resultRaw[slot] = 0
        }
        let answeredAtOnce = network.locationAnswersAtOnce.removeValue(forKey: id)
        let arrived = network.locationResults.removeValue(forKey: id) ?? (cancelled ? nil : answeredAtOnce)
        switch arrived {
        case .fix(let latitude, let longitude, let accuracy, let seconds)?:
            registers.resultRaw[1] = doubleBits(latitude)
            registers.resultRaw[2] = doubleBits(longitude)
            registers.resultRaw[3] = doubleBits(accuracy)
            registers.resultRaw[4] = doubleBits(seconds)
        case .failure(let code)?:
            registers.resultRaw[0] = code.rawValue
        case nil:
            registers.resultRaw[0] = cancelled ? cancelledLocationCode : LocationFailureCode.unavailable.rawValue
        }
    }

    private func finishHostDataRequest(_ registers: LibraryRegisters) -> TrapReason? {
        let id = registers.raw[0]
        let cancelled = registers.raw[1] != 0
        if network.pendingHostData?.id == id {
            network.pendingHostData = nil
        }
        if network.pendingHostAction?.id == id {
            network.pendingHostAction = nil
        }
        let answeredAtOnce = network.hostDataAnswersAtOnce.removeValue(forKey: id)
        let arrived = network.hostDataResults.removeValue(forKey: id) ?? (cancelled ? nil : answeredAtOnce)
        switch arrived {
        case .data(let bytes)?:
            chargeWork(bytes: bytes.count)
            guard bytes.count * MemoryLayout<Int>.size <= remainingBytes() else { return .memoryLimitExceeded }
            registers.resultRaw[0] = 0
            storeBytes(Array(bytes), into: registers.resultRefs)
            storeString("", into: registers.resultRefs + 1)
        case .text(let value)?:
            chargeWork(bytes: value.utf8.count)
            guard value.utf8.count <= remainingBytes() else { return .memoryLimitExceeded }
            registers.resultRaw[0] = 0
            storeBytes([UInt8](), into: registers.resultRefs)
            storeString(value, into: registers.resultRefs + 1)
        case .failure(let code)?:
            registers.resultRaw[0] = code.rawValue
            storeBytes([UInt8](), into: registers.resultRefs)
            storeString("", into: registers.resultRefs + 1)
        case nil:
            registers.resultRaw[0] = cancelled ? cancelledHostCode : HostCapabilityFailureCode.unavailable.rawValue
            storeBytes([UInt8](), into: registers.resultRefs)
            storeString("", into: registers.resultRefs + 1)
        }
        return nil
    }

    private func finishHostActionRequest(_ registers: LibraryRegisters) {
        let id = registers.raw[0]
        let cancelled = registers.raw[1] != 0
        if network.pendingHostAction?.id == id {
            network.pendingHostAction = nil
        }
        let answeredAtOnce = network.hostActionAnswersAtOnce.removeValue(forKey: id)
        let arrived = network.hostActionResults.removeValue(forKey: id) ?? (cancelled ? nil : answeredAtOnce)
        switch arrived {
        case .ok?:
            registers.resultRaw[0] = 0
        case .failure(let code)?:
            registers.resultRaw[0] = code.rawValue
        case nil:
            registers.resultRaw[0] = cancelled ? cancelledHostCode : HostCapabilityFailureCode.unavailable.rawValue
        }
    }

    private func finishRequest(_ registers: LibraryRegisters) -> TrapReason? {
        let id = registers.raw[0]
        let cancelled = registers.raw[1] != 0
        let result = network.results.removeValue(forKey: id)
        if network.pending?.id == id {
            network.pending = nil
        }
        switch cancelled ? .failure(.cancelled) : result ?? .failure(.cancelled) {
        case .success(let status, let bytes, let url):
            chargeWork(bytes: bytes.count)
            guard bytes.count * MemoryLayout<Int>.size <= remainingBytes() else { return .memoryLimitExceeded }
            registers.resultRaw[0] = 0
            registers.resultRaw[1] = status
            storeWidenedBytes(bytes, into: registers.resultRefs)
            storeString(url, into: registers.resultRefs + 1)
            storeString("", into: registers.resultRefs + 2)
        case .failure(let code):
            let index = urlErrorCodes.firstIndex { $0.code == code.rawValue } ?? 0
            registers.resultRaw[0] = index + 1
            registers.resultRaw[1] = 0
            storeBytes([UInt8](), into: registers.resultRefs)
            storeString("", into: registers.resultRefs + 1)
            storeString(foundationErrorText(of: URLError(code)), into: registers.resultRefs + 2)
        }
        return nil
    }
}

public func isValidURLScheme(_ scheme: String) -> Bool {
    guard let first = scheme.unicodeScalars.first, first.isASCII, CharacterSet.letters.contains(first) else { return false }
    return scheme.unicodeScalars.allSatisfy { $0.isASCII && (CharacterSet.alphanumerics.contains($0) || "+-.".unicodeScalars.contains($0)) }
}
