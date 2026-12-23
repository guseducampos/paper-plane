import Engine
import Foundation

public struct AgentSkill: Sendable, Equatable {
    public static let name = "render-cards"

    public let text: String

    public init(manifest: HostManifest) {
        text = "\(skillFile)\n\n\(contractGuide(for: manifest))\n"
    }

    @discardableResult
    public func write(toSkillsFolder folder: URL) throws -> URL {
        let skillFolder = folder.appending(path: Self.name, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: skillFolder, withIntermediateDirectories: true)
        let file = skillFolder.appending(path: "SKILL.md", directoryHint: .notDirectory)
        try Data(text.utf8).write(to: file, options: .atomic)
        return file
    }
}

private let skillFile = String(decoding: PackageResources.SKILL_md, as: UTF8.self)
    .trimmingCharacters(in: .whitespacesAndNewlines)

let skillGuide = withoutFrontMatter(skillFile)

private func withoutFrontMatter(_ text: String) -> String {
    let fence = "---\n"
    guard text.hasPrefix(fence), let end = text.dropFirst(fence.count).range(of: "\n\(fence)") else { return text }
    return text[end.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
}
