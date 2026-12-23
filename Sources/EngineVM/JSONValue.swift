import Foundation

public struct JSONSyntaxError: Error, Sendable, Equatable {}

public let maximumJSONValueNesting = 64

public indirect enum JSONValue: Sendable, Equatable {
    case null
    case bool(Bool)
    case integer(Int)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    public init(parsing data: Data) throws {
        guard !data.contains(0), isNestedWithinLimit(data), let parsed = try? JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed) else { throw JSONSyntaxError() }
        let value = JSONValue(foundationObject: parsed)
        guard value.hasOnlyFiniteNumbers else { throw JSONSyntaxError() }
        self = value
    }

    public init(parsing text: String) throws {
        try self.init(parsing: Data(text.utf8))
    }

    public init(encoding value: some Encodable) throws {
        try self.init(parsing: JSONEncoder().encode(value))
    }

    public init(foundationObject: Any) {
        switch foundationObject {
        case let number as NSNumber:
            self = Self.value(of: number)
        case let text as String:
            self = .string(text)
        case let elements as [Any]:
            self = .array(elements.map(JSONValue.init(foundationObject:)))
        case let members as [String: Any]:
            self = .object(members.mapValues(JSONValue.init(foundationObject:)))
        default:
            self = .null
        }
    }

    private var hasOnlyFiniteNumbers: Bool {
        switch self {
        case .number(let value): value.isFinite
        case .array(let elements): elements.allSatisfy(\.hasOnlyFiniteNumbers)
        case .object(let members): members.values.allSatisfy(\.hasOnlyFiniteNumbers)
        case .null, .bool, .integer, .string: true
        }
    }

    public var isNull: Bool { self == .null }

    public var bool: Bool? {
        guard case .bool(let value) = self else { return nil }
        return value
    }

    public var int: Int? {
        switch self {
        case .integer(let value): value
        case .number(let value): Int(exactly: value)
        default: nil
        }
    }

    public var double: Double? {
        switch self {
        case .integer(let value): Double(value)
        case .number(let value): value
        default: nil
        }
    }

    public var string: String? {
        guard case .string(let value) = self else { return nil }
        return value
    }

    public var array: [JSONValue]? {
        guard case .array(let elements) = self else { return nil }
        return elements
    }

    public var object: [String: JSONValue]? {
        guard case .object(let members) = self else { return nil }
        return members
    }

    public subscript(_ key: String) -> JSONValue? { object?[key] }

    public subscript(_ index: Int) -> JSONValue? {
        guard let elements = array, elements.indices.contains(index) else { return nil }
        return elements[index]
    }

    public func data(pretty: Bool = false) -> Data {
        var options: JSONSerialization.WritingOptions = [.fragmentsAllowed, .sortedKeys, .withoutEscapingSlashes]
        if pretty { options.insert(.prettyPrinted) }
        return (try? JSONSerialization.data(withJSONObject: foundationObject(number: shortestNumber), options: options)) ?? Data("null".utf8)
    }

    public func text(pretty: Bool = false) -> String {
        String(decoding: data(pretty: pretty), as: UTF8.self)
    }

    public var foundationObject: Any {
        foundationObject { NSNumber(value: $0) }
    }

    private func foundationObject(number: (Double) -> NSNumber) -> Any {
        switch self {
        case .null: NSNull()
        case .bool(let value): value
        case .integer(let value): value
        case .number(let value): value.isFinite ? number(value) : NSNull()
        case .string(let value): value
        case .array(let elements): elements.map { $0.foundationObject(number: number) }
        case .object(let members): members.mapValues { $0.foundationObject(number: number) }
        }
    }

    private static func value(of number: NSNumber) -> JSONValue {
        if CFGetTypeID(number) == CFBooleanGetTypeID() { return .bool(number.boolValue) }
        if !CFNumberIsFloatType(number), let exact = Int(exactly: number) { return .integer(exact) }
        return .number(number.doubleValue)
    }
}

private func shortestNumber(_ value: Double) -> NSNumber {
    guard (1e-15...1e20).contains(abs(value)) else { return NSNumber(value: value) }
    return NSDecimalNumber(string: value.description)
}

private func isNestedWithinLimit(_ data: Data) -> Bool {
    var depth = 0
    var isInString = false
    var isEscaped = false
    for byte in data {
        if isInString {
            if isEscaped {
                isEscaped = false
            } else if byte == UInt8(ascii: "\\") {
                isEscaped = true
            } else if byte == UInt8(ascii: "\"") {
                isInString = false
            }
            continue
        }
        switch byte {
        case UInt8(ascii: "\""): isInString = true
        case UInt8(ascii: "["), UInt8(ascii: "{"):
            depth += 1
            guard depth <= maximumJSONValueNesting else { return false }
        case UInt8(ascii: "]"), UInt8(ascii: "}"): depth -= 1
        default: break
        }
    }
    return true
}
