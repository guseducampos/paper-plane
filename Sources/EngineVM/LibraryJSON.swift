import EngineBytecode
import Foundation

private let decodingStackSize = 1 << 26
private let maximumDecodedInputBytes = 8_000_000
private let hostBytesPerDecodedInputByte = 64
private let decodeSetupSteps = 1_000
private let decodedBytesPerStep = 256
private let maximumInlineDecodedBytes = 256
private let schemaKey = CodingUserInfoKey(rawValue: "dynamic-ui.decoding-schema")

indirect enum DecodingShape: Sendable {
    case int
    case double
    case bool
    case string
    case date
    case uuid
    case url
    case optional(DecodingShape)
    case array(DecodingShape)
    case dictionary(DecodingShape)
    case nominal(Int)
}

enum DecodingNominal: Sendable {
    case structure(fields: [(key: String, shape: DecodingShape)], order: [Int])
    case strings([String])
    case integers([Int])
}

indirect enum DecodedValue {
    case raw(Int)
    case text(String)
    case absent
    case present(DecodedValue)
    case list([DecodedValue])
    case entries([(String, DecodedValue)])
    case fields([DecodedValue])
}

private final class DecodingContext: @unchecked Sendable {
    let nominals: [DecodingNominal]
    var next: DecodingShape = .int
    var dictionaryElements: [DecodingShape] = []

    init(nominals: [DecodingNominal]) {
        self.nominals = nominals
    }
}

private struct AnyKey: CodingKey {
    let stringValue: String
    let intValue: Int?

    init(stringValue: String) {
        self.stringValue = stringValue
        intValue = nil
    }

    init?(intValue: Int) {
        stringValue = String(intValue)
        self.intValue = intValue
    }
}

private struct DictionaryEntry: Decodable {
    let value: DecodedValue

    init(from decoder: any Decoder) throws {
        guard let schemaKey, let context = decoder.userInfo[schemaKey] as? DecodingContext, let shape = context.dictionaryElements.last else {
            throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "missing schema"))
        }
        value = try SchemaValue.decode(shape, from: decoder, context: context)
    }
}

private struct SchemaValue: Decodable {
    let value: DecodedValue

    init(from decoder: any Decoder) throws {
        guard let schemaKey, let context = decoder.userInfo[schemaKey] as? DecodingContext else {
            throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "missing schema"))
        }
        value = try Self.decode(context.next, from: decoder, context: context)
    }

    private static func nested(_ shape: DecodingShape, _ context: DecodingContext, _ decode: () throws -> SchemaValue) throws -> DecodedValue {
        context.next = shape
        return try decode().value
    }

    fileprivate static func decode(_ shape: DecodingShape, from decoder: any Decoder, context: DecodingContext) throws -> DecodedValue {
        switch shape {
        case .int:
            return .raw(try decoder.singleValueContainer().decode(Int.self))
        case .double:
            return .raw(Int(Int64(bitPattern: try decoder.singleValueContainer().decode(Double.self).bitPattern)))
        case .bool:
            return .raw(try decoder.singleValueContainer().decode(Bool.self) ? 1 : 0)
        case .string:
            return .text(try decoder.singleValueContainer().decode(String.self))
        case .date:
            let seconds = try decoder.singleValueContainer().decode(Date.self).timeIntervalSinceReferenceDate
            return .raw(Int(Int64(bitPattern: seconds.bitPattern)))
        case .uuid:
            return .text(try decoder.singleValueContainer().decode(UUID.self).uuidString)
        case .url:
            return .text(try decoder.singleValueContainer().decode(URL.self).absoluteString)
        case .optional(let wrapped):
            let container = try decoder.singleValueContainer()
            if container.decodeNil() { return .absent }
            return .present(try nested(wrapped, context) { try container.decode(SchemaValue.self) })
        case .array(let element):
            var container = try decoder.unkeyedContainer()
            var items: [DecodedValue] = []
            while !container.isAtEnd {
                items.append(try nested(element, context) { try container.decode(SchemaValue.self) })
            }
            return .list(items)
        case .dictionary(let element):
            context.dictionaryElements.append(element)
            defer { context.dictionaryElements.removeLast() }
            let table = try decoder.singleValueContainer().decode([String: DictionaryEntry].self)
            return .entries(table.map { ($0.key, $0.value.value) })
        case .nominal(let index):
            guard context.nominals.indices.contains(index) else {
                throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "unknown type"))
            }
            return try decodeNominal(context.nominals[index], from: decoder, context: context)
        }
    }

    private static func decodeNominal(_ nominal: DecodingNominal, from decoder: any Decoder, context: DecodingContext) throws -> DecodedValue {
        switch nominal {
        case .structure(let fields, let order):
            let container = try decoder.container(keyedBy: AnyKey.self)
            var values = [DecodedValue](repeating: .absent, count: fields.count)
            for index in order where fields.indices.contains(index) {
                let field = fields[index]
                let key = AnyKey(stringValue: field.key)
                if case .optional(let wrapped) = field.shape {
                    context.next = wrapped
                    values[index] = try container.decodeIfPresent(SchemaValue.self, forKey: key).map { .present($0.value) } ?? .absent
                } else {
                    values[index] = try nested(field.shape, context) { try container.decode(SchemaValue.self, forKey: key) }
                }
            }
            return .fields(values)
        case .strings(let values):
            let raw = try decoder.singleValueContainer().decode(String.self)
            guard let index = values.firstIndex(of: raw) else {
                throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Cannot initialize from invalid String value \(raw)"))
            }
            return .raw(index)
        case .integers(let values):
            let raw = try decoder.singleValueContainer().decode(Int.self)
            guard let index = values.firstIndex(of: raw) else {
                throw DecodingError.dataCorrupted(DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "Cannot initialize from invalid Int value \(raw)"))
            }
            return .raw(index)
        }
    }
}

struct DecodingRequest: @unchecked Sendable {
    let widenedBytes: [Int]
    let root: DecodingShape
    let nominals: [DecodingNominal]
    let keyStrategy: Int
    let dateStrategy: Int
}

struct TapeArrayInProgress {
    let tape: DecodingTape
    let array: Ref
    let empty: Ref
    var next = 0
}

struct DecodingTape: @unchecked Sendable {
    var raw: [Int] = []
    var text: [String?] = []
    var status = 0
    var description = ""
}

private final class TapeBox: @unchecked Sendable {
    var tape = DecodingTape()
}

func parseDecodingSchema(_ text: String) -> (root: DecodingShape, nominals: [DecodingNominal])? {
    guard let object = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any],
          let rootText = object["root"] as? String, let types = object["types"] as? [[String: Any]],
          let root = parseShape(Substring(rootText)) else {
        return nil
    }
    var nominals: [DecodingNominal] = []
    for entry in types {
        if let fields = entry["fields"] as? [[String: Any]], let order = entry["order"] as? [Int] {
            var parsed: [(key: String, shape: DecodingShape)] = []
            for field in fields {
                guard let key = field["key"] as? String, let typeText = field["type"] as? String, let shape = parseShape(Substring(typeText)) else { return nil }
                parsed.append((key, shape))
            }
            nominals.append(.structure(fields: parsed, order: order))
        } else if let strings = entry["strings"] as? [String] {
            nominals.append(.strings(strings))
        } else if let integers = entry["integers"] as? [Int] {
            nominals.append(.integers(integers))
        } else {
            return nil
        }
    }
    return (root, nominals)
}

private func parseShape(_ text: Substring) -> DecodingShape? {
    guard let first = text.first else { return nil }
    let rest = text.dropFirst()
    switch first {
    case "i": return .int
    case "d": return .double
    case "b": return .bool
    case "s": return .string
    case "t": return .date
    case "u": return .uuid
    case "r": return .url
    case "o": return parseShape(rest).map { .optional($0) }
    case "a": return parseShape(rest).map { .array($0) }
    case "m": return parseShape(rest).map { .dictionary($0) }
    case "n": return Int(rest).map { .nominal($0) }
    default: return nil
    }
}

private func decodingErrorStatus(_ error: any Error) -> Int {
    guard let decoding = error as? DecodingError else { return 4 }
    switch decoding {
    case .typeMismatch: return 1
    case .valueNotFound: return 2
    case .keyNotFound: return 3
    case .dataCorrupted: return 4
    @unknown default: return 4
    }
}

private func appendTape(_ value: DecodedValue, to tape: inout DecodingTape) {
    switch value {
    case .raw(let number):
        tape.raw.append(number)
        tape.text.append(nil)
    case .text(let string):
        tape.raw.append(0)
        tape.text.append(string)
    case .absent:
        tape.raw.append(0)
        tape.text.append(nil)
    case .present(let inner):
        tape.raw.append(1)
        tape.text.append(nil)
        appendTape(inner, to: &tape)
    case .list(let items):
        tape.raw.append(items.count)
        tape.text.append(nil)
        for item in items { appendTape(item, to: &tape) }
    case .entries(let entries):
        tape.raw.append(entries.count)
        tape.text.append(nil)
        for (key, item) in entries {
            tape.raw.append(0)
            tape.text.append(key)
            appendTape(item, to: &tape)
        }
    case .fields(let values):
        for item in values { appendTape(item, to: &tape) }
    }
}

func decodeJSON(_ request: DecodingRequest) -> DecodingTape {
    if request.widenedBytes.count <= maximumInlineDecodedBytes, Thread.isMainThread {
        return decodeJSONOnThisThread(request)
    }
    let box = TapeBox()
    let finished = DispatchSemaphore(value: 0)
    decodeJSONOnItsOwnThread(request) { tape in
        box.tape = tape
        finished.signal()
    }
    finished.wait()
    return box.tape
}

private func decodeJSONOnItsOwnThread(_ request: DecodingRequest, then deliver: @escaping @Sendable (DecodingTape) -> Void) {
    let thread = Thread {
        deliver(decodeJSONOnThisThread(request))
    }
    thread.stackSize = decodingStackSize
    thread.start()
}

public struct JSONDecodeJob: Sendable {
    let id: Int
    let request: DecodingRequest

    public func perform() -> JSONDecodeResult {
        JSONDecodeResult(id: id, tape: decodeJSON(request))
    }

    public func start(then deliver: @escaping @Sendable (JSONDecodeResult) -> Void) {
        let id = id
        guard request.widenedBytes.count > maximumInlineDecodedBytes else {
            deliver(JSONDecodeResult(id: id, tape: decodeJSONOnThisThread(request)))
            return
        }
        decodeJSONOnItsOwnThread(request) { tape in
            deliver(JSONDecodeResult(id: id, tape: tape))
        }
    }
}

public struct JSONDecodeResult: Sendable {
    let id: Int
    let tape: DecodingTape
}

private func decodeJSONOnThisThread(_ request: DecodingRequest) -> DecodingTape {
    var tape = DecodingTape()
    guard let schemaKey else {
        tape.status = 4
        return tape
    }
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = request.keyStrategy == 1 ? .convertFromSnakeCase : .useDefaultKeys
    switch request.dateStrategy {
    case 1: decoder.dateDecodingStrategy = .iso8601
    case 2: decoder.dateDecodingStrategy = .secondsSince1970
    case 3: decoder.dateDecodingStrategy = .millisecondsSince1970
    default: decoder.dateDecodingStrategy = .deferredToDate
    }
    let context = DecodingContext(nominals: request.nominals)
    context.next = request.root
    decoder.userInfo[schemaKey] = context
    do {
        let data = Data(request.widenedBytes.lazy.map { UInt8(truncatingIfNeeded: $0) })
        let decoded = try decoder.decode(SchemaValue.self, from: data)
        appendTape(decoded.value, to: &tape)
    } catch {
        tape = DecodingTape()
        tape.status = decodingErrorStatus(error)
        tape.description = foundationErrorText(of: error)
    }
    return tape
}

extension Machine {
    func performJSONOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .dataFromString:
            guard registers.string(0).utf8.count <= maximumConvertedBytes else { return .convertedTextTooLarge }
            let bytes = Array(registers.string(0).utf8)
            network.sliceCharge += bytes.count / decodedBytesPerStep
            guard bytes.count * MemoryLayout<Int>.size <= remainingBytes() else { return .memoryLimitExceeded }
            storeBytes(bytes, into: registers.resultRefs)
        case .stringFromData:
            guard arrayPointer(registers.refs[0]).pointee.count <= maximumConvertedBytes else { return .convertedTextTooLarge }
            let data = bytes(of: registers.refs[0])
            network.sliceCharge += data.count / decodedBytesPerStep
            storeOptionalString(String(data: data, encoding: .utf8), registers: registers)
        case .stringDecodingData:
            guard arrayPointer(registers.refs[0]).pointee.count <= maximumConvertedBytes else { return .convertedTextTooLarge }
            let data = bytes(of: registers.refs[0])
            network.sliceCharge += data.count / decodedBytesPerStep
            storeString(String(decoding: data, as: UTF8.self), into: registers.resultRefs)
        case .jsonDecode:
            guard let request = decodingRequest(registers) else { return decodingRequestTrap(registers) }
            return storeTape(decodeJSON(request), registers)
        case .jsonDecodeStart:
            guard let request = decodingRequest(registers) else { return decodingRequestTrap(registers) }
            let id = network.nextID
            network.nextID += 1
            network.decodeRequests[id] = request
            network.pendingDecode = id
            registers.resultRaw[0] = id
        case .jsonDecodeFinish:
            return finishDecode(registers.raw[0], registers)
        case .jsonEncode:
            return performJSONEncoding(registers)
        default:
            return nil
        }
        return nil
    }

    func bytes(of array: Ref) -> Data {
        let object = arrayPointer(array)
        guard let raw = object.pointee.raw, object.pointee.count > 0 else { return Data() }
        let stride = Int(object.pointee.rawStride)
        var data = Data(count: object.pointee.count)
        data.withUnsafeMutableBytes { buffer in
            for index in 0..<object.pointee.count {
                buffer[index] = UInt8(truncatingIfNeeded: raw[index * stride])
            }
        }
        return data
    }

    private func widenedBytes(of array: Ref) -> [Int] {
        let object = arrayPointer(array)
        guard let raw = object.pointee.raw, object.pointee.count > 0 else { return [] }
        let stride = Int(object.pointee.rawStride)
        guard stride == 1 else { return (0..<object.pointee.count).map { raw[$0 * stride] } }
        return Array(UnsafeBufferPointer(start: raw, count: object.pointee.count))
    }

    func storeBytes(_ bytes: some Collection<UInt8>, into slot: UnsafeMutablePointer<Ref>) {
        let made = heap.makeArray(rawStride: 1, refStride: 0, capacity: bytes.count)
        let array = arrayPointer(made)
        if let raw = array.pointee.raw {
            let copied = bytes.withContiguousStorageIfAvailable { buffer in
                for index in 0..<buffer.count {
                    raw[index] = Int(buffer[index])
                }
            }
            if copied == nil {
                for (index, byte) in bytes.enumerated() {
                    raw[index] = Int(byte)
                }
            }
        }
        array.pointee.count = bytes.count
        heap.release(slot.pointee)
        slot.pointee = made
    }

    func storeWidenedBytes(_ bytes: [Int], into slot: UnsafeMutablePointer<Ref>) {
        let made = heap.makeArray(rawStride: 1, refStride: 0, capacity: bytes.count)
        let array = arrayPointer(made)
        if let raw = array.pointee.raw {
            bytes.withUnsafeBufferPointer { buffer in
                if let base = buffer.baseAddress {
                    raw.update(from: base, count: buffer.count)
                }
            }
        }
        array.pointee.count = bytes.count
        heap.release(slot.pointee)
        slot.pointee = made
    }

    public func takePendingDecode() -> JSONDecodeJob? {
        guard let id = network.pendingDecode else { return nil }
        network.pendingDecode = nil
        return network.decodeRequests[id].map { JSONDecodeJob(id: id, request: $0) }
    }

    public func completeDecode(_ result: JSONDecodeResult) {
        guard network.decodeRequests[result.id] != nil else { return }
        network.decodeResults[result.id] = result.tape
    }

    private func finishDecode(_ id: Int, _ registers: LibraryRegisters) -> TrapReason? {
        if network.pendingDecode == id {
            network.pendingDecode = nil
        }
        let request = network.decodeRequests.removeValue(forKey: id)
        if let progress = network.tapeInProgress, progress.id == id {
            network.tapeInProgress = nil
            var built = progress.built
            fillTapeArray(&built, upTo: built.tape.raw.count)
            return storeBuiltTape(built, registers)
        }
        if let tape = network.decodeResults.removeValue(forKey: id) {
            return storeTape(tape, registers)
        }
        guard let request else { return .invalidNumericConversion }
        return storeTape(decodeJSON(request), registers)
    }

    private func decodingRequest(_ registers: LibraryRegisters) -> DecodingRequest? {
        let count = arrayPointer(registers.refs[0]).pointee.count
        network.sliceCharge += decodeSetupSteps + count / decodedBytesPerStep
        guard count <= maximumDecodedInputBytes, count * hostBytesPerDecodedInputByte <= remainingBytes(), let schema = parseDecodingSchema(registers.string(1)) else { return nil }
        let bytes = widenedBytes(of: registers.refs[0])
        return DecodingRequest(widenedBytes: bytes, root: schema.root, nominals: schema.nominals, keyStrategy: registers.raw[0], dateStrategy: registers.raw[1])
    }

    private func decodingRequestTrap(_ registers: LibraryRegisters) -> TrapReason {
        parseDecodingSchema(registers.string(1)) == nil ? .invalidNumericConversion : .memoryLimitExceeded
    }

    private func storeTape(_ tape: DecodingTape, _ registers: LibraryRegisters) -> TrapReason? {
        guard var built = beginTapeArray(tape, chargingTheSlice: true) else { return .memoryLimitExceeded }
        fillTapeArray(&built, upTo: tape.raw.count)
        return storeBuiltTape(built, registers)
    }

    private func storeBuiltTape(_ built: TapeArrayInProgress, _ registers: LibraryRegisters) -> TrapReason? {
        heap.release(built.empty)
        registers.resultRaw[0] = built.tape.status
        heap.release(registers.resultRefs[0])
        registers.resultRefs[0] = built.array
        storeString(built.tape.description, into: registers.resultRefs + 1)
        return nil
    }

    private func beginTapeArray(_ tape: DecodingTape, chargingTheSlice: Bool) -> TapeArrayInProgress? {
        if chargingTheSlice {
            network.sliceCharge += tape.raw.count
        } else {
            stepsUsed += tape.raw.count
        }
        guard tape.raw.count * 2 * MemoryLayout<Int>.size <= remainingBytes() else { return nil }
        let made = heap.makeArray(rawStride: 1, refStride: 1, capacity: tape.raw.count)
        return TapeArrayInProgress(tape: tape, array: made, empty: heap.makeString(""))
    }

    private func fillTapeArray(_ built: inout TapeArrayInProgress, upTo end: Int) {
        let array = arrayPointer(built.array)
        let stop = min(end, built.tape.raw.count)
        guard let raw = array.pointee.raw, let refs = array.pointee.refs, built.next < stop else { return }
        for index in built.next..<stop {
            raw[index] = built.tape.raw[index]
            if let text = built.tape.text[index] {
                (refs + index).initialize(to: heap.makeString(text))
            } else {
                retain(built.empty)
                (refs + index).initialize(to: built.empty)
            }
            array.pointee.count = index + 1
        }
        built.next = stop
    }

    public func prepareDecodedTape(entries: Int) -> Bool {
        guard let id = network.tapeInProgress?.id ?? network.decodeResults.keys.first else { return true }
        if network.tapeInProgress == nil {
            guard let tape = network.decodeResults[id], let built = beginTapeArray(tape, chargingTheSlice: false) else { return true }
            network.decodeResults[id] = nil
            network.tapeInProgress = (id, built)
        }
        guard var progress = network.tapeInProgress else { return true }
        fillTapeArray(&progress.built, upTo: progress.built.next + entries)
        network.tapeInProgress = progress
        return progress.built.next >= progress.built.tape.raw.count
    }

    func releaseTapeInProgress() {
        guard let progress = network.tapeInProgress else { return }
        heap.release(progress.built.array)
        heap.release(progress.built.empty)
        network.tapeInProgress = nil
    }
}
