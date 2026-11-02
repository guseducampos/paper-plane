import BindingGenerator
import Foundation

func runTool(_ arguments: [String]) -> String? {
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
    process.arguments = arguments
    process.standardOutput = pipe
    guard (try? process.run()) != nil else { return nil }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
}

guard let sdk = runTool(["--sdk", "macosx", "--show-sdk-path"]) else {
    print("cannot find the macOS SDK")
    exit(1)
}

let output = bindingOutputs(interfaces: frameworkInterfaces(sdk: sdk).compactMap {
    try? String(contentsOfFile: $0, encoding: .utf8)
})
guard let output else {
    print("cannot read the framework interfaces")
    exit(1)
}
for (path, text) in output.files {
    do {
        try text.write(toFile: path, atomically: true, encoding: .utf8)
    } catch {
        print("cannot write \(path): \(error)")
        exit(1)
    }
}
print("\(output.entryCount) APIs, \(output.callableCount) callable")
