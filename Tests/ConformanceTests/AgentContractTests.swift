import Engine
import Foundation
@testable import PaperPlaneAgent
import Testing

private let manifestJSON = """
{
  "types": {
    "Flight": {
      "description": "One flight\\nfound by a search",
      "type": "object",
      "properties": {
        "id": {"type": "string"}, "price": {"type": "integer"}, "note": {"type": ["string", "null"]}, "class": {"type": "string", "enum": ["economy", "first"]},
        "departs-at": {"type": "string", "description": "local time"}, "extra": {}, "legs": {"type": "array", "items": {"type": "object", "properties": {"from": {"type": "string"}, "to": {"type": "string"}}, "required": ["from", "to"]}}
      },
      "required": ["id", "price", "class", "departs-at", "legs"]
    },
    "Text": {"type": "object", "properties": {"value": {"type": "string"}}, "required": ["value"]},
    "Folder": {"type": "object", "properties": {"name": {"type": "string"}, "inside": {"type": "array", "items": {"$ref": "Folder"}}, "parent": {"$ref": "Folder"}}, "required": ["name", "inside"]},
    "Names": {"type": "array", "items": {"type": "string"}},
    "Endless": {"type": "array", "items": {"$ref": "Endless"}}
  },
  "data": {
    "trip": {"$ref": "Flight", "description": "The trip on screen"},
    "weather by city": {"type": "object", "additionalProperties": {"type": "number"}},
    "titles": {"$ref": "Names"},
    "note": {"$ref": "Text"},
    "folders": {"$ref": "Folder"},
    "endless": {"$ref": "Endless"},
    "anything": {}
  },
  "actions": {
    "search_flights": {
      "description": "Finds flights",
      "input": {"type": "object", "properties": {"maxPrice": {"type": "integer"}, "nonstop": {"type": "boolean"}}, "required": ["maxPrice"]},
      "output": {"type": "array", "items": {"$ref": "Flight"}},
      "requiresApproval": false
    },
    "book_flight": {
      "description": "Books a flight.",
      "input": {"type": "object", "properties": {"flight": {"type": "string"}}, "required": ["flight"]},
      "output": {"type": "object", "properties": {"confirmation": {"type": "string"}}, "required": ["confirmation"]}
    },
    "select": {
      "input": {"type": "object", "properties": {"flight": {"type": "string"}}, "required": ["flight"]},
      "requiresApproval": false
    }
  }
}
"""

private func contractProgram(for manifest: HostManifest) -> String {
    let guide = ContractGuide(manifest)
    let reads = guide.data.enumerated().compactMap { index, use in
        use.result.map { "@MainActor\nfunc read\(index)() async throws -> \($0) {\n    try JSONDecoder().decode(\($0).self, from: \(use.expression))\n}" }
    }
    let calls = guide.calls.enumerated().compactMap { index, use -> String? in
        guard let input = use.input, let result = use.result else { return nil }
        return "@MainActor\nfunc call\(index)(_ input: \(input)) async throws -> \(result) {\n    try JSONDecoder().decode(\(result).self, from: \(use.expression))\n}"
    }
    let events = guide.events.enumerated().compactMap { index, use in
        use.input.map { "@MainActor\nfunc emit\(index)(_ input: \($0)) async throws {\n    \(use.expression)\n}" }
    }
    return (["import Capabilities\nimport SwiftUI"] + guide.types + reads + calls + events + ["print(\"ready\")"]).joined(separator: "\n\n") + "\n"
}

@Test func theGeneratedContractCompilesWithSwiftcAndTheEngine() async throws {
    let manifest = try HostManifest(json: manifestJSON)
    let program = contractProgram(for: manifest)
    guard case .compiled = compileProgram(source: program, manifest: manifest) else {
        Issue.record("\(compileProgram(source: program, manifest: manifest))\n\(program)")
        return
    }
    #expect(try await NativeCompiler.swiftcAccepts(source: program), "\(program)")
}

@Test(arguments: ["```swift card\n", "```swift\n"])
func theCardsInTheSkillCompileWithSwiftc(opening: String) async throws {
    let text = AgentSkill(manifest: try HostManifest()).text
    let card = try #require(text.components(separatedBy: "\n\(opening)").last?.components(separatedBy: "\n```").first)
    #expect(try await NativeCompiler.swiftcAccepts(source: card), "\(card)")
}

@Test func theCommandLinePrintsTheSkillAndChecksACardAgainstTheManifest() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: "paperplane-skill-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    func file(_ name: String, _ text: String) throws -> String {
        let url = folder.appending(path: name)
        try Data(text.utf8).write(to: url)
        return url.path
    }
    func paperplane(_ arguments: String...) async throws -> ProcessOutput {
        try await ProcessRunner.run(executable: paperplaneExecutable, arguments: arguments, timeout: 60)
    }
    let manifest = try file("app.json", manifestJSON)
    let printed = try await paperplane("skill", "--manifest", manifest)
    #expect(printed.exit == .exited(0))
    #expect(String(decoding: printed.stdout, as: UTF8.self) == AgentSkill(manifest: try HostManifest(json: manifestJSON)).text)

    func card(reading name: String) -> String {
        "import SwiftUI\nimport Capabilities\nstruct ContentView: View { var body: some View { Text(\"a\").task { _ = try? await HostData.read(\"\(name)\") } } }\n"
    }
    let known = try file("Known.swift", card(reading: "trip"))
    let unknown = try file("Unknown.swift", card(reading: "trips"))
    let library = try file("Library.swift", "struct Unused { }\n")
    for included in [[], ["--include", library]] {
        let accepted = try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["check", known, "--manifest", manifest] + included, timeout: 60)
        #expect(accepted.exit == .exited(0), "\(accepted.stderrText)")
        let refused = try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["check", unknown, "--manifest", manifest] + included, timeout: 60)
        #expect(refused.exit == .exited(1))
        #expect((refused.stderrText + String(decoding: refused.stdout, as: UTF8.self)).contains("unknownName"))
    }
    for mistake in [["skill", manifest], ["skill", "--manifest", folder.path + "/missing.json"], ["run", known, "--manifest", manifest], ["add", "--spm", folder.path, "--manifest", manifest]] {
        #expect(try await ProcessRunner.run(executable: paperplaneExecutable, arguments: mistake, timeout: 60).exit == .exited(2), "\(mistake)")
    }
}
