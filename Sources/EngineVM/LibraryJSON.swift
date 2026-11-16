import EngineBytecode
import Foundation

private let decodingStackSize = 1 << 26
private let schemaKey = CodingUserInfoKey(rawValue: "dynamic-ui.decoding-schema")

indirect enum DecodingShape: Sendable {
    case int
    case double
    case bool
    case string
    case date
    case uuid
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

    private static func decode(_ shape: DecodingShape, from decoder: any Decoder, context: DecodingContext) throws -> DecodedValue {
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
            let container = try decoder.container(keyedBy: AnyKey.self)
            var entries: [(String, DecodedValue)] = []
            for key in container.allKeys {
                entries.append((key.stringValue, try nested(element, context) { try container.decode(SchemaValue.self, forKey: key) }))
            }
            return .entries(entries)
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
    let data: Data
    let root: DecodingShape
    let nominals: [DecodingNominal]
    let keyStrategy: Int
    let dateStrategy: Int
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
    let box = TapeBox()
    let finished = DispatchSemaphore(value: 0)
    let thread = Thread {
        box.tape = decodeJSONOnThisThread(request)
        finished.signal()
    }
    thread.stackSize = decodingStackSize
    thread.start()
    finished.wait()
    return box.tape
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
        let decoded = try decoder.decode(SchemaValue.self, from: request.data)
        appendTape(decoded.value, to: &tape)
    } catch {
        tape = DecodingTape()
        tape.status = decodingErrorStatus(error)
        tape.description = error.localizedDescription
    }
    return tape
}

extension Machine {
    func performJSONOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .dataFromString:
            let bytes = Array(registers.string(0).utf8)
            chargeWork(bytes: bytes.count)
            guard bytes.count * MemoryLayout<Int>.size <= remainingBytes() else { return .memoryLimitExceeded }
            storeBytes(bytes, into: registers.resultRefs)
        case .stringFromData:
            let data = bytes(of: registers.refs[0])
            chargeWork(bytes: data.count)
            storeOptionalString(String(data: data, encoding: .utf8), registers: registers)
        case .stringDecodingData:
            let data = bytes(of: registers.refs[0])
            chargeWork(bytes: data.count)
            storeString(String(decoding: data, as: UTF8.self), into: registers.resultRefs)
        case .jsonDecode:
            return decodeIntoTape(registers)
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

    func storeBytes(_ bytes: some Collection<UInt8>, into slot: UnsafeMutablePointer<Ref>) {
        let made = heap.makeArray(rawStride: 1, refStride: 0, capacity: bytes.count)
        let array = arrayPointer(made)
        if let raw = array.pointee.raw {
            for (index, byte) in bytes.enumerated() {
                raw[index] = Int(byte)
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

    private func decodeIntoTape(_ registers: LibraryRegisters) -> TrapReason? {
        let data = bytes(of: registers.refs[0])
        chargeWork(bytes: data.count)
        guard let schema = parseDecodingSchema(registers.string(1)) else { return .invalidNumericConversion }
        guard data.count <= remainingBytes() else { return .memoryLimitExceeded }
        let tape = decodeJSON(DecodingRequest(data: data, root: schema.root, nominals: schema.nominals, keyStrategy: registers.raw[0], dateStrategy: registers.raw[1]))
        stepsUsed += tape.raw.count
        guard tape.raw.count * 2 * MemoryLayout<Int>.size <= remainingBytes() else { return .memoryLimitExceeded }
        registers.resultRaw[0] = tape.status
        let made = heap.makeArray(rawStride: 1, refStride: 1, capacity: tape.raw.count)
        let array = arrayPointer(made)
        if let raw = array.pointee.raw, let refs = array.pointee.refs {
            let empty = heap.makeString("")
            for index in tape.raw.indices {
                raw[index] = tape.raw[index]
                if let text = tape.text[index] {
                    (refs + index).initialize(to: heap.makeString(text))
                } else {
                    retain(empty)
                    (refs + index).initialize(to: empty)
                }
            }
            heap.release(empty)
        }
        array.pointee.count = tape.raw.count
        heap.release(registers.resultRefs[0])
        registers.resultRefs[0] = made
        storeString(tape.description, into: registers.resultRefs + 1)
        return nil
    }
}
