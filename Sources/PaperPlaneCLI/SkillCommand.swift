import Engine
import Foundation
import PaperPlaneAgent

func readManifest(_ path: String?) -> HostManifest? {
    guard let path else { return try? HostManifest() }
    guard let json = FileManager.default.contents(atPath: path) else {
        printError("cannot read \(path)")
        return nil
    }
    do {
        return try HostManifest(json: json)
    } catch {
        printError("\(path): \(error)")
        return nil
    }
}

func printSkill(manifestPath: String?) -> Int32 {
    guard let manifest = readManifest(manifestPath) else { return 2 }
    FileHandle.standardOutput.write(Data(AgentSkill(manifest: manifest).text.utf8))
    return 0
}
