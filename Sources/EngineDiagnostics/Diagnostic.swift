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

public struct SourceFile: Sendable, Hashable {
    public let name: String
    public let content: String
    public let isLibrary: Bool
    public let module: String?

    public init(name: String, content: String, isLibrary: Bool = false) {
        self.name = name
        self.content = content
        self.isLibrary = isLibrary
        self.module = nil
    }

    public init(name: String, content: String, module: String) {
        self.name = name
        self.content = content
        self.isLibrary = true
        self.module = module
    }

    init(name: String, content: String, isLibrary: Bool, module: String?) {
        self.name = name
        self.content = content
        self.isLibrary = isLibrary
        self.module = module
    }

    public func withContent(_ content: String) -> SourceFile {
        SourceFile(name: name, content: content, isLibrary: isLibrary, module: module)
    }
}

public struct SourcePosition: Sendable, Hashable {
    public let file: String?
    public let line: Int
    public let column: Int

    public init(file: String? = nil, line: Int, column: Int) {
        self.file = file
        self.line = line
        self.column = column
    }

    public static let unknown = SourcePosition(line: 0, column: 0)
}

public struct Diagnostic: Sendable, Hashable {
    public let code: DiagnosticCode
    public let file: String?
    public let line: Int
    public let column: Int
    public let item: String
    public let alternative: String?

    public init(code: DiagnosticCode, position: SourcePosition, item: String, alternative: String? = nil) {
        self.code = code
        self.file = position.file
        self.line = position.line
        self.column = position.column
        self.item = item
        self.alternative = alternative
    }
}
