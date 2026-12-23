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

@Test func theInstructionsCardCompilesWithSwiftc() async throws {
    let text = AgentInstructions(manifest: try HostManifest()).text
    let card = try #require(text.components(separatedBy: "```swift card\n").last?.components(separatedBy: "\n```").first)
    #expect(try await NativeCompiler.swiftcAccepts(source: card), "\(card)")
}
