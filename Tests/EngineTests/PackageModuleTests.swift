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
