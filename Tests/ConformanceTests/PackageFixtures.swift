import CryptoKit
import Engine
import EngineHarness
import Foundation

struct PackageFixture: Sendable {
    let name: String
    let directory: URL

    var digest: String {
        var hasher = SHA256()
        for file in ConformancePackages.regularFiles(under: directory) {
            hasher.update(data: Data(file.path.dropFirst(directory.path.count).utf8))
            hasher.update(data: (try? Data(contentsOf: file)) ?? Data())
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

enum PackageFixtures {
    static let root = ConformanceLayout.conformanceRoot.appending(path: "Packages")
    static let programFileName = ConformancePackages.programFileName

    static let all: [String: PackageFixture] = ConformancePackages.fixtureDirectories(in: root).mapValues { directory in
        PackageFixture(name: directory.lastPathComponent, directory: directory)
    }

    private static let builder = PackageFixtureBuilder()

    static func imported(by source: String) -> [PackageFixture] {
        ConformancePackages.importedNames(by: source).compactMap { all[$0] }
    }

    static func compile(source: String) throws -> CompileResult {
        guard let input = try ConformancePackages.input(for: source, packages: root) else { return compileProgram(source: source) }
        return compileProgram(files: input.files, resources: input.resources)
    }

    static func run(source: String, capabilities: CapabilityAccess = .none) throws -> RunResult {
        guard let input = try ConformancePackages.input(for: source, packages: root) else { return runProgram(source: source, capabilities: capabilities) }
        return runProgram(files: input.files, resources: input.resources, capabilities: capabilities)
    }

    static func cacheKey(for source: String) -> String {
        imported(by: source).map { "\n\($0.name)-\($0.digest)" }.joined()
    }

    static func swiftcInputs(for source: String) async throws -> (arguments: [String], bundles: [URL]) {
        var arguments: [String] = []
        var bundles: [URL] = []
        for fixture in imported(by: source) {
            let products = try await builder.products(of: fixture)
            arguments += ["-I", products.path, "-L", products.path, "-l\(fixture.name)"]
            let items = (try? FileManager.default.contentsOfDirectory(at: products, includingPropertiesForKeys: nil)) ?? []
            bundles += items.filter { $0.pathExtension == "bundle" }
        }
        return (arguments, bundles)
    }
}

actor PackageFixtureBuilder {
    private var builds: [String: Task<URL, any Error>] = [:]

    func products(of fixture: PackageFixture) async throws -> URL {
        if let build = builds[fixture.name] { return try await build.value }
        let build = Task { try await Self.build(fixture) }
        builds[fixture.name] = build
        return try await build.value
    }

    private static func build(_ fixture: PackageFixture) async throws -> URL {
        let scratch = NativeCompiler.cacheRoot.appending(path: "package-\(fixture.name)-\(fixture.digest.prefix(16))")
        let products = scratch.appending(path: "out/Products/Debug")
        if !FileManager.default.fileExists(atPath: products.appending(path: "lib\(fixture.name).a").path) {
            let output = try await ProcessRunner.run(
                executable: NativeCompiler.swiftcExecutable,
                arguments: ["swift", "build", "--package-path", fixture.directory.path, "--scratch-path", scratch.path, "--product", fixture.name],
                timeout: 600
            )
            guard output.exit == .exited(0) else {
                throw NativeCompilationFailure(diagnostics: "swift build of the \(fixture.name) fixture failed:\n\(output.stderrText)\(String(decoding: output.stdout, as: UTF8.self))")
            }
        }
        return products
    }
}
