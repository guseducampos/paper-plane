public enum DiagnosticCode: String, Sendable, CaseIterable {
    case syntaxError
    case unsupportedSyntax
    case unsupportedType
    case unsupportedMember
    case unknownName
    case typeMismatch
    case wrongArguments
    case ambiguous
    case immutableAssignment
    case missingReturn
    case nonExhaustiveSwitch
    case actorIsolation
    case invalidConstant
    case overlappingAccess
    case newerThanSystem
    case unavailableOnPlatform
    case unhandledError
    case asyncContext
    case internalError
}

public struct SourcePosition: Sendable, Hashable {
    public let line: Int
    public let column: Int

    public init(line: Int, column: Int) {
        self.line = line
        self.column = column
    }

    public static let unknown = SourcePosition(line: 0, column: 0)
}

public struct Diagnostic: Sendable, Hashable {
    public let code: DiagnosticCode
    public let line: Int
    public let column: Int
    public let item: String
    public let alternative: String?

    public init(code: DiagnosticCode, position: SourcePosition, item: String, alternative: String? = nil) {
        self.code = code
        self.line = position.line
        self.column = position.column
        self.item = item
        self.alternative = alternative
    }
}
