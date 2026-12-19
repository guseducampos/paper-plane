import Foundation
import Testing

private let repositoryRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .standardizedFileURL

private let documentedFolders = ["Sources", "Tests", "Scripts", "Conformance", "Docs", "Benchmarks", "Examples", "Integration", ".agents/skills", ".claude/agents"]
private let namedRoots = ["Sources", "Tests", "Scripts", "Conformance", "Docs", "Benchmarks", "Examples", "Integration", ".agents", ".claude"]
private let foldersOfFetchedOrBuiltFiles: Set<String> = [".build", "vendor"]
private let pathsMadeByScripts: Set<String> = ["Benchmarks/web/vendor"]
private let commandsThatBuildThisPackage = ["swift build", "swift run", "swift test"]
private let waysAScriptChoosesItsSwiftSyntaxMode = ["swiftsyntax-mode.sh", "ios-common.sh", "unset PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS"]
private let scriptsThatNeverBuildThisPackage: Set<String> = ["build-swiftsyntax-frameworks.sh", "bench-suite.sh"]
private let pathCharacters = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_./+-")
private let wrappingPunctuation = Set("\"'(),;")

private struct MarkdownDocument {
    private(set) var prose: [String] = []
    private(set) var code: [String] = []
    private(set) var headings: Set<String> = []

    init(_ text: String) {
        var insideFence = false
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            if line.drop(while: { $0 == " " }).hasPrefix("```") {
                insideFence.toggle()
                continue
            }
            if insideFence {
                code.append(String(line))
                continue
            }
            var proseOfLine = ""
            for (index, piece) in line.split(separator: "`", omittingEmptySubsequences: false).enumerated() {
                if index.isMultiple(of: 2) {
                    proseOfLine += piece
                } else {
                    code.append(String(piece))
                }
            }
            prose.append(proseOfLine)
            if line.hasPrefix("#") {
                headings.insert(anchor(ofHeading: line))
            }
        }
    }

    var linkTargets: [String] {
        prose.flatMap { line in
            line.split(separator: "](", omittingEmptySubsequences: false).dropFirst().compactMap { afterBracket in
                afterBracket.split(separator: ")", maxSplits: 1, omittingEmptySubsequences: false).first?
                    .split(separator: " ").first
                    .map(String.init)
            }
        }
        .filter { !$0.contains(":") }
    }

    var namedPaths: [String] {
        code.flatMap { $0.split(whereSeparator: \.isWhitespace) }.compactMap(repositoryPath)
    }
}

private func anchor(ofHeading line: Substring) -> String {
    let title = line.drop(while: { $0 == "#" }).drop(while: { $0 == " " }).lowercased()
    let kept = title.filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" || $0 == " " }
    return kept.replacing(" ", with: "-")
}

private func repositoryPath(_ token: Substring) -> String? {
    var name = token
    while let first = name.first, wrappingPunctuation.contains(first) { name.removeFirst() }
    while let last = name.last, wrappingPunctuation.contains(last) { name.removeLast() }
    let parts = name.split(separator: ":", omittingEmptySubsequences: false)
    guard let path = parts.first, parts.dropFirst().allSatisfy({ $0.allSatisfy(\.isNumber) }) else { return nil }
    var trimmed = path
    while let last = trimmed.last, last == "." || last == "/" { trimmed.removeLast() }
    guard trimmed.allSatisfy(pathCharacters.contains), namedRoots.contains(where: { trimmed.hasPrefix($0 + "/") }) else { return nil }
    return String(trimmed)
}

private func markdownDocuments() throws -> [String] {
    let topLevel = try FileManager.default.contentsOfDirectory(atPath: repositoryRoot.path).filter { $0.hasSuffix(".md") }
    return (topLevel + documentedFolders.flatMap(markdownDocuments)).sorted()
}

private func markdownDocuments(in folder: String) -> [String] {
    guard let walk = FileManager.default.enumerator(at: repositoryRoot.appending(path: folder), includingPropertiesForKeys: nil) else { return [] }
    var found: [String] = []
    for case let entry as URL in walk {
        if foldersOfFetchedOrBuiltFiles.contains(entry.lastPathComponent.lowercased()) {
            walk.skipDescendants()
        } else if entry.pathExtension == "md", let path = relativePath(of: entry) {
            found.append(path)
        }
    }
    return found
}

private func document(at path: String) throws -> MarkdownDocument {
    MarkdownDocument(try String(contentsOf: repositoryRoot.appending(path: path), encoding: .utf8))
}

private final class RepositoryFiles {
    private var entriesByFolder: [String: Set<String>] = [:]

    func exists(_ path: String) -> Bool {
        var folder = ""
        for component in path.split(separator: "/") {
            guard entries(of: folder).contains(String(component)) else { return false }
            folder = folder.isEmpty ? String(component) : "\(folder)/\(component)"
        }
        return true
    }

    private func entries(of folder: String) -> Set<String> {
        if let known = entriesByFolder[folder] { return known }
        let listed = Set((try? FileManager.default.contentsOfDirectory(atPath: repositoryRoot.appending(path: folder).path)) ?? [])
        entriesByFolder[folder] = listed
        return listed
    }
}

private func brokenLinks(in documents: [String: MarkdownDocument]) throws -> [String] {
    let files = RepositoryFiles()
    var headingsByPath: [String: Set<String>] = documents.mapValues(\.headings)
    var broken: [String] = []
    for (name, parsed) in documents.sorted(by: { $0.key < $1.key }) {
        for target in parsed.linkTargets {
            let parts = target.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)
            let linksToItself = parts[0].isEmpty
            let file = linksToItself
                ? name
                : relativePath(of: repositoryRoot.appending(path: name).deletingLastPathComponent().appending(path: String(parts[0])))
            guard let file, linksToItself || files.exists(file) else {
                broken.append("\(name) links to \(target), which does not exist")
                continue
            }
            guard parts.count == 2, file.hasSuffix(".md") else { continue }
            if headingsByPath[file] == nil {
                headingsByPath[file] = try document(at: file).headings
            }
            if headingsByPath[file]?.contains(String(parts[1])) != true {
                broken.append("\(name) links to \(target), and \(file) has no such heading")
            }
        }
    }
    return broken
}

private func relativePath(of url: URL) -> String? {
    let prefix = repositoryRoot.path + "/"
    let path = url.standardizedFileURL.path
    return path.hasPrefix(prefix) ? String(path.dropFirst(prefix.count)) : nil
}

private func scriptsThatBuildWithoutChoosingASwiftSyntaxMode(_ scripts: [String: String]) -> [String] {
    scripts.filter { name, text in
        !scriptsThatNeverBuildThisPackage.contains(name)
            && commandsThatBuildThisPackage.contains(where: text.contains)
            && !waysAScriptChoosesItsSwiftSyntaxMode.contains(where: text.contains)
    }
    .keys.sorted()
}

@Test func theDocumentScannerReadsLinksPathsAndHeadings() {
    let parsed = MarkdownDocument("""
        # Check a `change`
        See [the map](Docs/Map.md#use-it "Map"), [`paperplane`](Sources/PaperPlaneCLI/PaperPlaneCLI.md) and [the site](https://example.com/a).
        Run `Scripts/run.sh Examples/one.swift` or read `Sources/Engine/Run.swift:12:4`, never `Sources/<target>/<target>.md`.
        ```sh
        swift run paperplane check Conformance/Rejected/actor.swift
        [not a link](Docs/Ignored.md)
        ```
        """)
    #expect(parsed.headings == ["check-a-change"])
    #expect(parsed.linkTargets == ["Docs/Map.md#use-it", "Sources/PaperPlaneCLI/PaperPlaneCLI.md"])
    #expect(parsed.namedPaths == ["Scripts/run.sh", "Examples/one.swift", "Sources/Engine/Run.swift", "Conformance/Rejected/actor.swift"])
}

@Test func aLinkToAMissingFileOrHeadingIsReported() throws {
    let broken = try brokenLinks(in: [
        "Docs/Sample.md": MarkdownDocument("""
            # Sample
            [gone](Missing.md), [kept](Architecture.md), [miscased](architecture.md), [lost](#nowhere), [here](#sample), [outside](../../../elsewhere.md)
            """),
    ])
    #expect(broken == [
        "Docs/Sample.md links to Missing.md, which does not exist",
        "Docs/Sample.md links to architecture.md, which does not exist",
        "Docs/Sample.md links to #nowhere, and Docs/Sample.md has no such heading",
        "Docs/Sample.md links to ../../../elsewhere.md, which does not exist",
    ])
}

@Test func aPathExistsOnlyInTheLetterCaseItHasOnDisk() {
    let files = RepositoryFiles()
    #expect(files.exists("Docs/Architecture.md"))
    #expect(files.exists("Sources/Engine"))
    #expect(!files.exists("docs/Architecture.md"))
    #expect(!files.exists("Docs/architecture.md"))
    #expect(!files.exists("Sources/Engine/engine.md"))
    #expect(!files.exists("Docs/Gone.md"))
}

@Test func sharedSkillsResolveThroughTheCompatibilityLink() throws {
    let link = repositoryRoot.appending(path: ".claude/skills")
    let target = try FileManager.default.destinationOfSymbolicLink(atPath: link.path)
    #expect(target == "../.agents/skills")
    for skill in ["coding-round", "high-performance-swift"] {
        let entry = link.appending(path: "\(skill)/SKILL.md")
        #expect(FileManager.default.isReadableFile(atPath: entry.path))
    }
}

@Test func everyMarkdownLinkLeadsToAFileAndHeading() throws {
    let names = try markdownDocuments()
    #expect(names.contains("AGENTS.md"))
    #expect(names.contains(".agents/skills/coding-round/SKILL.md"))
    #expect(names.contains(".agents/skills/coding-round/references/review.md"))
    #expect(names.contains(".agents/skills/high-performance-swift/SKILL.md"))
    var documents: [String: MarkdownDocument] = [:]
    for name in names {
        documents[name] = try document(at: name)
    }
    let broken = try brokenLinks(in: documents)
    #expect(broken.isEmpty, "\(broken.joined(separator: "\n"))")
}

@Test func everyRepositoryPathNamedInADocumentExists() throws {
    let files = RepositoryFiles()
    var missing: [String] = []
    var checked = 0
    for name in try markdownDocuments() {
        for path in Set(try document(at: name).namedPaths).sorted() where !pathsMadeByScripts.contains(path) {
            checked += 1
            if !files.exists(path) {
                missing.append("\(name) names \(path), which does not exist")
            }
        }
    }
    #expect(checked > 100)
    #expect(missing.isEmpty, "\(missing.joined(separator: "\n"))")
}

@Test func everyTargetFolderHasAReadme() throws {
    let files = RepositoryFiles()
    for folder in ["Sources", "Tests"] {
        let targets = try FileManager.default.contentsOfDirectory(at: repositoryRoot.appending(path: folder), includingPropertiesForKeys: [.isDirectoryKey])
            .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
        #expect(!targets.isEmpty)
        for target in targets {
            let doc = "\(target.lastPathComponent).md"
            #expect(files.exists("\(folder)/\(target.lastPathComponent)/\(doc)"), "\(folder)/\(target.lastPathComponent) has no \(doc)")
        }
    }
}

@Test func aScriptThatBuildsWithoutChoosingItsSwiftSyntaxModeIsReported() {
    let reported = scriptsThatBuildWithoutChoosingASwiftSyntaxMode([
        "plain.sh": "cd repo\nswift build -c release",
        "helper.sh": "source Scripts/swiftsyntax-mode.sh \"$PWD\"\nswift test",
        "simulator.sh": "source \"$(dirname \"$0\")/ios-common.sh\"\nswift build",
        "consumer.sh": "unset PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS\nswift run Headless",
        "quiet.sh": "echo done",
        "bench-suite.sh": "echo 'Build with swift build -c release'",
    ])
    #expect(reported == ["plain.sh"])
}

@Test func everyScriptThatBuildsThePackageChoosesItsSwiftSyntaxMode() throws {
    let folder = repositoryRoot.appending(path: "Scripts")
    var scripts: [String: String] = [:]
    for name in try FileManager.default.contentsOfDirectory(atPath: folder.path) where name.hasSuffix(".sh") {
        scripts[name] = try String(contentsOf: folder.appending(path: name), encoding: .utf8)
    }
    #expect(scripts.count > 5)
    #expect(scriptsThatNeverBuildThisPackage.isSubset(of: scripts.keys))
    let reported = scriptsThatBuildWithoutChoosingASwiftSyntaxMode(scripts)
    #expect(reported.isEmpty, "\(reported.joined(separator: ", ")) build the package without loading Scripts/swiftsyntax-mode.sh")
}
