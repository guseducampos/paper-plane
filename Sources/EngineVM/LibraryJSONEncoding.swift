import EngineBytecode
import Foundation

private let encodingStackSize = 1 << 26
private let encodeSetupSteps = 1_000
private let bytesPerEncodedStep = 256
private let hostBytesPerEncodedNode = 192
private let hostBytesPerEncodedTextByte = 4
private let maximumInlineEncodedEntries = 64
private let maximumInlineEncodedNesting = 16

private struct EncodedKey: CodingKey {
    let stringValue: String
    let intValue: Int? = nil

    init(stringValue: String) {
        self.stringValue = stringValue
    }

    init?(intValue: Int) {
        nil
    }
}

private indirect enum EncodableNode: Encodable {
    case int(Int)
    case double(Double)
    case bool(Bool)
    case string(String)
    case date(Date)
    case uuid(UUID)
    case url(URL)
    case null
    case list([EncodableNode])
    case table([String: EncodableNode])
    case object([(key: String, value: EncodableNode)])

    func encode(to encoder: any Encoder) throws {
        if case .object(let fields) = self {
            var container = encoder.container(keyedBy: EncodedKey.self)
            for field in fields {
                try container.encode(field.value, forKey: EncodedKey(stringValue: field.key))
            }
            return
        }
        var container = encoder.singleValueContainer()
        switch self {
        case .int(let value): try container.encode(value)
        case .double(let value): try container.encode(value)
        case .bool(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .date(let value): try container.encode(value)
        case .uuid(let value): try container.encode(value)
        case .url(let value): try container.encode(value)
        case .null: try container.encodeNil()
        case .list(let items): try container.encode(items)
        case .table(let entries): try container.encode(entries)
        case .object: break
        }
    }
}

private enum TapeFailure: Error {
    case malformed
    case tooDeep
    case tooLarge
    case tooMany
    case tooMuchText
}

private struct EncodingTapeReader {
    let raw: UnsafeMutablePointer<Int>?
    let refs: UnsafeMutablePointer<Ref>?
    let rawStride: Int
    let refStride: Int
    let count: Int
    let nominals: [DecodingNominal]
    let hostByteBudget: Int
    let prettyPrinted: Bool
    var cursor = 0
    var nodes = 0
    var textBytes = 0

    var hostBytes: Int {
        nodes * hostBytesPerEncodedNode + textBytes * hostBytesPerEncodedTextByte
    }

    private mutating func nextRaw() throws -> Int {
        guard cursor < count, let raw else { throw TapeFailure.malformed }
        defer { cursor += 1 }
        return raw[cursor * rawStride]
    }

    private mutating func nextText() throws -> String {
        guard cursor < count, let refs else { throw TapeFailure.malformed }
        defer { cursor += 1 }
        let text = stringValue(refs[cursor * refStride])
        try count(textOf: text)
        guard hostBytes <= hostByteBudget else { throw TapeFailure.tooLarge }
        return text
    }

    private mutating func count(textOf text: String) throws {
        try count(bytes: text.utf8.count)
    }

    private mutating func count(bytes: Int) throws {
        textBytes += bytes
        guard textBytes <= maximumEncodedTextBytes else { throw TapeFailure.tooMuchText }
    }

    private mutating func nextDouble() throws -> Double {
        Double(bitPattern: UInt64(bitPattern: Int64(try nextRaw())))
    }

    private mutating func count(_ items: Int) throws -> Int {
        guard items >= 0 else { throw TapeFailure.malformed }
        return items
    }

    mutating func node(_ shape: DecodingShape, depth: Int) throws -> EncodableNode {
        nodes += 1
        guard nodes <= maximumEncodedValues else { throw TapeFailure.tooMany }
        if prettyPrinted {
            try count(bytes: 2 * depth + 2)
        }
        guard hostBytes <= hostByteBudget else { throw TapeFailure.tooLarge }
        switch shape {
        case .int: return .int(try nextRaw())
        case .double: return .double(try nextDouble())
        case .bool: return .bool(try nextRaw() != 0)
        case .date: return .date(Date(timeIntervalSinceReferenceDate: try nextDouble()))
        case .string: return .string(try nextText())
        case .uuid:
            guard let value = UUID(uuidString: try nextText()) else { throw TapeFailure.malformed }
            return .uuid(value)
        case .url:
            guard let value = URL(string: try nextText()) else { throw TapeFailure.malformed }
            return .url(value)
        case .optional(let wrapped):
            return try nextRaw() == 0 ? .null : try node(wrapped, depth: depth)
        case .array(let element):
            let nested = try enter(depth)
            let total = try count(try nextRaw())
            var items: [EncodableNode] = []
            for _ in 0..<total {
                items.append(try node(element, depth: nested))
            }
            return .list(items)
        case .dictionary(let element):
            let nested = try enter(depth)
            let total = try count(try nextRaw())
            var entries: [String: EncodableNode] = [:]
            for _ in 0..<total {
                let key = try nextText()
                entries[key] = try node(element, depth: nested)
            }
            return .table(entries)
        case .nominal(let index):
            guard nominals.indices.contains(index) else { throw TapeFailure.malformed }
            return try nominal(nominals[index], depth: depth)
        }
    }

    private mutating func enter(_ depth: Int) throws -> Int {
        let nested = depth + 1
        guard nested <= maximumEncodedNesting else { throw TapeFailure.tooDeep }
        return nested
    }

    private mutating func nominal(_ nominal: DecodingNominal, depth: Int) throws -> EncodableNode {
        switch nominal {
        case .structure(let fields, _):
            let nested = try enter(depth)
            var encoded: [(key: String, value: EncodableNode)] = []
            for field in fields {
                if case .optional(let wrapped) = field.shape {
                    guard try nextRaw() != 0 else { continue }
                    try count(textOf: field.key)
                    encoded.append((field.key, try node(wrapped, depth: nested)))
                } else {
                    try count(textOf: field.key)
                    encoded.append((field.key, try node(field.shape, depth: nested)))
                }
            }
            return .object(encoded)
        case .strings(let values):
            let index = try nextRaw()
            guard values.indices.contains(index) else { throw TapeFailure.malformed }
            try count(textOf: values[index])
            return .string(values[index])
        case .integers(let values):
            let index = try nextRaw()
            guard values.indices.contains(index) else { throw TapeFailure.malformed }
            return .int(values[index])
        }
    }
}

private struct EncodingJob: @unchecked Sendable {
    var reader: EncodingTapeReader
    let root: DecodingShape
    let keyStrategy: Int
    let dateStrategy: Int
    let formatting: Int
}

private enum EncodingResult: @unchecked Sendable {
    case encoded(Data)
    case invalidValue(String)
    case trapped(TrapReason)
}

private struct EncodingOutcome: Sendable {
    var result = EncodingResult.trapped(.invalidNumericConversion)
    var nodes = 0
    var textBytes = 0
    var outputBytes = 0
}

private final class EncodingOutcomeBox: @unchecked Sendable {
    var outcome = EncodingOutcome()
}

struct EncodingSchema {
    let root: DecodingShape
    let nominals: [DecodingNominal]
    let nesting: Int
}

private func parseEncodingSchema(_ text: String) -> EncodingSchema? {
    guard let parsed = parseDecodingSchema(text),
          let object = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any],
          let nesting = object["nesting"] as? Int else { return nil }
    return EncodingSchema(root: parsed.root, nominals: parsed.nominals, nesting: nesting)
}

private func outputFormatting(_ bits: Int) -> JSONEncoder.OutputFormatting {
    var formatting: JSONEncoder.OutputFormatting = []
    if bits & 1 != 0 { formatting.insert(.prettyPrinted) }
    if bits & 2 != 0 { formatting.insert(.sortedKeys) }
    if bits & 4 != 0 { formatting.insert(.withoutEscapingSlashes) }
    return formatting
}

private func configuredEncoder(_ job: EncodingJob) -> JSONEncoder {
    let encoder = JSONEncoder()
    encoder.keyEncodingStrategy = job.keyStrategy == 1 ? .convertToSnakeCase : .useDefaultKeys
    switch job.dateStrategy {
    case 1: encoder.dateEncodingStrategy = .iso8601
    case 2: encoder.dateEncodingStrategy = .secondsSince1970
    case 3: encoder.dateEncodingStrategy = .millisecondsSince1970
    default: encoder.dateEncodingStrategy = .deferredToDate
    }
    encoder.outputFormatting = outputFormatting(job.formatting)
    return encoder
}

private func readAndEncode(_ job: EncodingJob) -> EncodingOutcome {
    var reader = job.reader
    let result = encodedResult(&reader, job)
    var outcome = EncodingOutcome(result: result, nodes: reader.nodes, textBytes: reader.textBytes)
    if case .encoded(let data) = result {
        outcome.outputBytes = data.count
    }
    return outcome
}

private func encodedResult(_ reader: inout EncodingTapeReader, _ job: EncodingJob) -> EncodingResult {
    let root: EncodableNode
    do {
        root = try reader.node(job.root, depth: 0)
    } catch TapeFailure.tooDeep {
        return .invalidValue(foundationErrorText(of: EncodingError.invalidValue(0, EncodingError.Context(codingPath: [], debugDescription: ""))))
    } catch TapeFailure.tooLarge {
        return .trapped(.memoryLimitExceeded)
    } catch TapeFailure.tooMany {
        return .trapped(.encodedValueTooLarge)
    } catch TapeFailure.tooMuchText {
        return .trapped(.encodedTextTooLarge)
    } catch {
        return .trapped(.invalidNumericConversion)
    }
    guard reader.cursor == reader.count else { return .trapped(.invalidNumericConversion) }
    do {
        return .encoded(try configuredEncoder(job).encode(root))
    } catch {
        return .invalidValue(foundationErrorText(of: error))
    }
}

private func readAndEncode(_ job: EncodingJob, onItsOwnThread: Bool) -> EncodingOutcome {
    guard onItsOwnThread else { return readAndEncode(job) }
    let box = EncodingOutcomeBox()
    let finished = DispatchSemaphore(value: 0)
    let thread = Thread {
        box.outcome = readAndEncode(job)
        finished.signal()
    }
    thread.stackSize = encodingStackSize
    thread.start()
    finished.wait()
    return box.outcome
}

extension Machine {
    func performJSONEncoding(_ registers: LibraryRegisters) -> TrapReason? {
        let tape = arrayPointer(registers.refs[0])
        let entries = tape.pointee.count
        guard entries <= maximumEncodedValues else { return .encodedValueTooLarge }
        guard let schema = encodingSchema(registers.string(1)) else { return .invalidNumericConversion }
        let room = remainingBytes()
        let reader = EncodingTapeReader(
            raw: tape.pointee.raw, refs: tape.pointee.refs,
            rawStride: Int(tape.pointee.rawStride), refStride: Int(tape.pointee.refStride), count: entries,
            nominals: schema.nominals, hostByteBudget: room, prettyPrinted: registers.raw[2] & 1 != 0
        )
        let job = EncodingJob(reader: reader, root: schema.root, keyStrategy: registers.raw[0], dateStrategy: registers.raw[1], formatting: registers.raw[2])
        let isSmall = entries <= maximumInlineEncodedEntries && schema.nesting <= maximumInlineEncodedNesting
        let outcome = readAndEncode(job, onItsOwnThread: !isSmall)
        network.sliceCharge += encodeSetupSteps + outcome.nodes + (outcome.textBytes + outcome.outputBytes) / bytesPerEncodedStep
        return storeEncoding(outcome.result, registers)
    }

    private func encodingSchema(_ text: String) -> EncodingSchema? {
        if let known = network.encodingSchemas[text] { return known }
        guard let parsed = parseEncodingSchema(text) else { return nil }
        network.encodingSchemas[text] = parsed
        return parsed
    }

    private func storeEncoding(_ result: EncodingResult, _ registers: LibraryRegisters) -> TrapReason? {
        switch result {
        case .encoded(let data):
            guard data.count * MemoryLayout<Int>.size <= remainingBytes() else { return .memoryLimitExceeded }
            registers.resultRaw[0] = 0
            storeBytes(data, into: registers.resultRefs)
            storeString("", into: registers.resultRefs + 1)
        case .invalidValue(let description):
            registers.resultRaw[0] = 1
            storeBytes(Data(), into: registers.resultRefs)
            storeString(description, into: registers.resultRefs + 1)
        case .trapped(let reason):
            return reason
        }
        return nil
    }
}
