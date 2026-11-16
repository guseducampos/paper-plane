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

func interfaces(_ platform: InterfacePlatform) -> [String] {
    guard let sdkName = sdkNames[platform], let sdk = runTool(["--sdk", sdkName, "--show-sdk-path"]), !sdk.isEmpty else {
        print("cannot find the \(platform.rawValue) SDK")
        exit(1)
    }
    return frameworkInterfaces(sdk: sdk, platform: platform).compactMap {
        try? String(contentsOfFile: $0, encoding: .utf8)
    }
}

guard let output = bindingOutputs(macOSInterfaces: interfaces(.macOS), iOSInterfaces: interfaces(.iOS)) else {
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
