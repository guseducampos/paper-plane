import Engine
import Foundation
import Testing

private func module(_ name: String, _ files: [String: String]) -> [SourceFile] {
    files.keys.sorted().map { SourceFile(name: "\(name)/\($0)", content: files[$0] ?? "", module: name) }
}

private func diagnostics(of files: [SourceFile]) -> [Diagnostic] {
    if case .rejected(let diagnostics) = compileProgram(files: files) { return diagnostics }
    return []
}

private func reports(_ files: [SourceFile], _ code: DiagnosticCode, file: String, line: Int) -> Bool {
    diagnostics(of: files).contains { $0.code == code && $0.file == file && $0.line == line }
}

private let tokens = module("Tokens", [
    "Tokens.swift": """
    public let tokenName = "tokens"
    let internalToken = 7

    public struct Palette {
        public let name: String

        public init(name: String) {
            self.name = name
        }

        func secret() -> Int { internalToken }
    }
    """,
])

@Suite
struct PackageModuleTests {
    @Test func eachFileMustImportTheModuleWhoseNamesItUses() {
        let first = SourceFile(name: "First.swift", content: "import Tokens\nfunc greet() {\n    print(tokenName)\n}\n", isLibrary: true)
        let second = SourceFile(name: "Second.swift", content: "func describe() -> String {\n    tokenName\n}\n", isLibrary: true)
        let entry = SourceFile(name: "main.swift", content: "greet()\nprint(describe())\n")
        #expect(reports(tokens + [first, second, entry], .unknownName, file: "Second.swift", line: 2))
        let importing = SourceFile(name: "Second.swift", content: "import Tokens\nfunc describe() -> String {\n    tokenName\n}\n", isLibrary: true)
        #expect(runProgram(files: tokens + [first, importing, entry]).output == "tokens\ntokens\n")
    }

    @Test func aModuleCannotImportItself() {
        let selfImporting = module("Tokens", ["Tokens.swift": "import Tokens\npublic let tokenName = \"tokens\"\n"])
        let entry = SourceFile(name: "main.swift", content: "import Tokens\nprint(tokenName)\n")
        #expect(reports(selfImporting + [entry], .unsupportedSyntax, file: "Tokens/Tokens.swift", line: 1))
    }

    @Test func aPackageFileHoldsNoTopLevelCode() {
        let running = module("Tokens", ["Tokens.swift": "public let tokenName = \"tokens\"\nprint(tokenName)\n"])
        let entry = SourceFile(name: "main.swift", content: "import Tokens\nprint(tokenName)\n")
        #expect(reports(running + [entry], .unsupportedSyntax, file: "Tokens/Tokens.swift", line: 2))
    }

    @Test func aPackageCannotSeeTheProgramsNames() {
        let reaching = module("Tokens", ["Tokens.swift": "public func reach() -> Int {\n    programValue\n}\n"])
        let entry = SourceFile(name: "main.swift", content: "import Tokens\nlet programValue = 3\nprint(reach())\n")
        #expect(reports(reaching + [entry], .unknownName, file: "Tokens/Tokens.swift", line: 2))
    }

    @Test func aModuleSeesAnotherModulesPublicNamesOnlyWhenItImportsIt() {
        let importing = module("Kit", [
            "Kit.swift": """
            import Tokens

            public func kitName() -> String {
                "kit with \\(tokenName) \\(Palette(name: "warm").name)"
            }
            """,
        ])
        let entry = SourceFile(name: "main.swift", content: "import Kit\nprint(kitName())\n")
        #expect(runProgram(files: tokens + importing + [entry]).output == "kit with tokens warm\n")

        let entryReachingThrough = SourceFile(name: "main.swift", content: "import Kit\nprint(tokenName)\n")
        #expect(reports(tokens + importing + [entryReachingThrough], .unknownName, file: "main.swift", line: 2))

        let reachingInternals = module("Kit", ["Kit.swift": "import Tokens\n\npublic func kitValue() -> Int {\n    internalToken\n}\n"])
        let entryCallingKit = SourceFile(name: "main.swift", content: "import Kit\nprint(kitValue())\n")
        #expect(reports(tokens + reachingInternals + [entryCallingKit], .unsupportedMember, file: "Kit/Kit.swift", line: 4))
    }

    @Test func twoPackagesCannotDeclareTheSameName() {
        let other = module("Other", ["Other.swift": "public let tokenName = \"other\"\n"])
        let entry = SourceFile(name: "main.swift", content: "import Tokens\nprint(tokenName)\n")
        #expect(reports(tokens + other + [entry], .ambiguous, file: "Other/Other.swift", line: 1))
    }

    @Test func aPackageGenericFunctionInstantiatedByTheProgramReadsThePackagesInternals() {
        let generic = module("Kit", [
            "Kit.swift": """
            let scale = 10

            func scaled(_ value: Int) -> Int {
                value * scale
            }

            public func describe<Value: Equatable>(_ value: Value, times: Int) -> String {
                "\\(value) x \\(scaled(times))"
            }
            """,
        ])
        let entry = SourceFile(name: "main.swift", content: "import Kit\nprint(describe(\"a\", times: 2))\nprint(describe(5, times: 1))\n")
        let result = runProgram(files: generic + [entry])
        #expect(result.output == "a x 20\n5 x 10\n", "\(result.outcome)")
    }

    @Test func aPackageGenericViewInstantiatedByTheProgramReadsThePackagesInternals() {
        let generic = module("Kit", [
            "Kit.swift": """
            import SwiftUI

            let rowSpacing = 6.0

            func rowTitle(_ text: String) -> String {
                text.uppercased()
            }

            public struct TitledList<Item: Identifiable, Row: View>: View {
                let title: String
                let items: [Item]
                let row: (Item) -> Row

                public init(title: String, items: [Item], @ViewBuilder row: @escaping (Item) -> Row) {
                    self.title = title
                    self.items = items
                    self.row = row
                }

                public var body: some View {
                    VStack(spacing: rowSpacing) {
                        Text(rowTitle(title))
                        ForEach(items) { item in
                            row(item)
                        }
                    }
                }
            }
            """,
        ])
        let entry = SourceFile(
            name: "main.swift",
            content: """
            import SwiftUI
            import Kit

            struct Fruit: Identifiable {
                let id: Int
                let name: String
            }

            struct ContentView: View {
                let fruits = [Fruit(id: 1, name: "Apple"), Fruit(id: 2, name: "Pear")]

                var body: some View {
                    TitledList(title: "fruits", items: fruits) { fruit in
                        Text(fruit.name)
                    }
                }
            }
            """
        )
        let files = generic + [entry]
        guard case .compiled(let compiled) = compileProgram(files: files) else {
            Issue.record("expected the program to compile: \(diagnostics(of: files))")
            return
        }
        #expect(compiled.hasRootView)
    }

    @Test func aPublicStructsMemberwiseInitializerStaysInsideItsModule() {
        let kit = module("Kit", [
            "Kit.swift": """
            public struct Inset {
                public var top: Double
            }

            public let standardInset = Inset(top: 4)
            """,
        ])
        let reading = SourceFile(name: "main.swift", content: "import Kit\nprint(standardInset.top)\n")
        #expect(runProgram(files: kit + [reading]).output == "4.0\n")
        let creating = SourceFile(name: "main.swift", content: "import Kit\nprint(Inset(top: 1).top)\n")
        #expect(reports(kit + [creating], .unsupportedMember, file: "main.swift", line: 2))
    }
}

@Suite
struct PackageSurfaceTests {
    @Test func aPublicSignatureCannotUseAnInternalType() {
        let kit = module("Kit", ["Kit.swift": "struct Hidden {\n    var value = 1\n}\n\npublic func makeHidden() -> Hidden {\n    Hidden()\n}\n"])
        let entry = SourceFile(name: "main.swift", content: "import Kit\nprint(1)\n")
        #expect(reports(kit + [entry], .typeMismatch, file: "Kit/Kit.swift", line: 5))
    }

    @Test func aPublicFieldCannotHaveAnInternalType() {
        let kit = module("Kit", ["Kit.swift": "struct Hidden {\n    var value = 1\n}\n\npublic struct Shown {\n    public var hidden: Hidden\n}\n"])
        let entry = SourceFile(name: "main.swift", content: "import Kit\nprint(1)\n")
        #expect(reports(kit + [entry], .typeMismatch, file: "Kit/Kit.swift", line: 6))
    }

    @Test func aPublicDefaultValueCannotReadAnInternalName() {
        let kit = module("Kit", ["Kit.swift": "enum Base {\n    static let value = 2\n}\n\npublic func scaled(_ value: Int = Base.value) -> Int {\n    value\n}\n"])
        let entry = SourceFile(name: "main.swift", content: "import Kit\nprint(scaled())\n")
        #expect(reports(kit + [entry], .unsupportedMember, file: "Kit/Kit.swift", line: 5))
        let publicBase = module("Kit", ["Kit.swift": "public enum Base {\n    public static let value = 2\n    static let hidden = 3\n}\n\npublic func scaled(_ value: Int = Base.value) -> Int {\n    value\n}\n\nfunc tripled(_ value: Int = Base.hidden) -> Int {\n    value\n}\n"])
        #expect(runProgram(files: publicBase + [entry]).output == "2\n")
    }

    @Test func aPackagesPrivateTypeMayShareAProgramTypesName() {
        let kit = module("Kit", ["Kit.swift": "private struct Row {}\n\nextension Row {\n    func label() -> String { \"row\" }\n}\n\npublic func kitLabel() -> String {\n    Row().label()\n}\n"])
        let entry = SourceFile(name: "main.swift", content: "import Kit\nstruct Row {\n    let name = \"mine\"\n}\nprint(kitLabel(), Row().name)\n")
        let result = runProgram(files: kit + [entry])
        #expect(result.output == "row mine\n", "\(result.outcome)")
    }

    @Test func aTopLevelGuardBindingCollidesWithAPackageName() {
        let kit = module("Kit", ["Kit.swift": "let prefix = \"kit\"\n\npublic func kitPrefix() -> String {\n    prefix\n}\n"])
        let entry = SourceFile(name: "main.swift", content: "import Kit\nguard let prefix = Optional(\"mine\") else { fatalError() }\nprint(prefix, kitPrefix())\n")
        #expect(reports(kit + [entry], .ambiguous, file: "main.swift", line: 2))
    }

    @Test func aModuleCannotTakeALibraryModulesName() {
        let named = module("SwiftUI", ["Kit.swift": "public let value = 1\n"])
        let entry = SourceFile(name: "main.swift", content: "print(1)\n")
        #expect(reports(named + [entry], .unsupportedSyntax, file: "SwiftUI/Kit.swift", line: 1))
    }

    @Test func twoModulesCannotImportEachOther() {
        let first = module("First", ["First.swift": "import Second\n\npublic let one = 1\n"])
        let second = module("Second", ["Second.swift": "import First\n\npublic let two = 2\n"])
        let entry = SourceFile(name: "main.swift", content: "import First\nprint(one)\n")
        #expect(reports(first + second + [entry], .unsupportedSyntax, file: "First/First.swift", line: 1))
    }

    @Test func aStateViewInitializerCannotUseSelfBeyondItsStoredProperties() {
        let entry = SourceFile(name: "main.swift", content: """
        import SwiftUI

        struct Counter: View {
            @State private var count = 0
            let label: String

            init() {
                label = "count"
                let copy = self
                print(copy.label)
            }

            var body: some View {
                Text(label)
            }
        }

        struct ContentView: View {
            var body: some View {
                Counter()
            }
        }
        """)
        #expect(reports([entry], .unsupportedSyntax, file: "main.swift", line: 9))
    }
}

@Suite
struct PackageVisibilityHoleTests {
    @Test func anInternalProtocolCannotBeNamedFromTheProgram() {
        let kit = module("Kit", ["Kit.swift": "protocol Styled {\n    var name: String { get }\n}\n\npublic struct Plain: Styled {\n    public let name = \"p\"\n    public init() {}\n}\n"])
        let entry = SourceFile(name: "main.swift", content: "import Kit\nlet styled: Styled = Plain()\nprint(styled.name)\n")
        #expect(diagnostics(of: kit + [entry]).contains { $0.file == "main.swift" && $0.line == 2 })
    }

    @Test func anInternalOperatorCannotBeUsedFromTheProgram() {
        let kit = module("Kit", ["Kit.swift": "public struct Code {\n    public let raw: Int\n\n    public init(raw: Int) {\n        self.raw = raw\n    }\n\n    static func == (lhs: Code, rhs: Code) -> Bool {\n        lhs.raw % 10 == rhs.raw % 10\n    }\n}\n"])
        let entry = SourceFile(name: "main.swift", content: "import Kit\nprint(Code(raw: 1) == Code(raw: 11))\n")
        #expect(diagnostics(of: kit + [entry]).contains { $0.file == "main.swift" && $0.line == 2 })
    }

    @Test func programBindingsFromPatternsStayHiddenFromPackages() {
        let kit = module("Kit", ["Kit.swift": "public func reach() -> Int {\n    secret\n}\n"])
        let guarded = SourceFile(name: "main.swift", content: "import Kit\nguard case let secret? = Optional(5) else { fatalError() }\nprint(reach())\n")
        #expect(reports(kit + [guarded], .unknownName, file: "Kit/Kit.swift", line: 2))
        let tupled = SourceFile(name: "main.swift", content: "import Kit\nlet (secret, other) = (5, 6)\nprint(reach(), other)\n")
        #expect(reports(kit + [tupled], .unknownName, file: "Kit/Kit.swift", line: 2))
    }

    @Test func aPackagesPrivateProtocolCannotBeNamedFromTheProgram() {
        let kit = module("Kit", ["Kit.swift": "private protocol Named {\n    var name: String { get }\n}\n\npublic func kitValue() -> Int {\n    1\n}\n"])
        let entry = SourceFile(name: "main.swift", content: "import Kit\nstruct Mine: Named {\n    let name = \"m\"\n}\nlet named: any Named = Mine()\nprint(named.name, kitValue())\n")
        #expect(reports(kit + [entry], .unknownName, file: "main.swift", line: 2))
    }

    @Test func aPublicGlobalCannotHaveAnInternalType() {
        let kit = module("Kit", ["Kit.swift": "struct Hidden {\n    var value = 1\n}\n\npublic let shared = Hidden()\n"])
        let entry = SourceFile(name: "main.swift", content: "import Kit\nprint(1)\n")
        #expect(reports(kit + [entry], .typeMismatch, file: "Kit/Kit.swift", line: 5))
    }

    @Test func manyImportsOfAPackageWithManyPublicNamesCompileQuickly() {
        let names = (0..<3_000).map { "public func f\($0)() {}\n" }.joined()
        let kit = module("Kit", ["Kit.swift": names])
        let imports = String(repeating: "import Kit\n", count: 3_000)
        let entry = SourceFile(name: "main.swift", content: imports + "f1()\n")
        let (result, timings) = compileProgramTimed(files: kit + [entry])
        if case .rejected(let diagnostics) = result {
            Issue.record("rejected: \(diagnostics.prefix(3))")
        }
        #expect(timings.cpuTime < .seconds(1), "\(timings.cpuTime)")
    }
}
