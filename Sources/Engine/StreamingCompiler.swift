import EngineDiagnostics
import EngineParse
import EngineResolve

public struct StreamingProgress: Sendable, Equatable {
    public let completeItemCount: Int
    public let completePrefixBytes: Int
    public let totalBytes: Int
    public let hasIncompleteTail: Bool
    public let declaredNames: [String]
    public let diagnostics: [Diagnostic]
    public let elapsed: Duration

    public init(
        completeItemCount: Int,
        completePrefixBytes: Int,
        totalBytes: Int,
        hasIncompleteTail: Bool,
        declaredNames: [String],
        diagnostics: [Diagnostic],
        elapsed: Duration
    ) {
        self.completeItemCount = completeItemCount
        self.completePrefixBytes = completePrefixBytes
        self.totalBytes = totalBytes
        self.hasIncompleteTail = hasIncompleteTail
        self.declaredNames = declaredNames
        self.diagnostics = diagnostics
        self.elapsed = elapsed
    }
}

public enum StreamingStep: Sendable {
    case unchanged(StreamingProgress)
    case progress(StreamingProgress)
    case ready(CompiledProgram, StreamingProgress)
    case failed([Diagnostic])
}

public final class StreamingCompiler {
    private let libraries: [SourceFile]
    private let resources: PackageResourceSet
    private let entryName: String
    private let system: SystemVersion
    private let platform: TargetPlatform
    private let manifest: HostManifest?
    private var buffer = ""
    private var scanner = TopLevelBoundaryScanner()
    private var lastCompletePrefixBytes = 0
    private var lastCompiledPrefixBytes = -1
    private var lastItemCount = 0
    private var lastDeclaredNames: [String] = []
    private var lastDiagnostics: [Diagnostic] = []
    private var cachedCompleteProgram: CompiledProgram?
    private var cachedCompleteSourceBytes = -1
    public private(set) var latestProgram: CompiledProgram?

    public var source: String { buffer }

    public init(
        libraries: [SourceFile] = [],
        resources: PackageResourceSet = .none,
        entryName: String = "Stream.swift",
        system: SystemVersion = .current,
        platform: TargetPlatform = .current,
        manifest: HostManifest? = nil
    ) {
        self.libraries = libraries
        self.resources = resources
        self.entryName = entryName
        self.system = system
        self.platform = platform
        self.manifest = manifest
    }

    public func reset() {
        buffer = ""
        scanner = TopLevelBoundaryScanner()
        lastCompletePrefixBytes = 0
        lastCompiledPrefixBytes = -1
        lastItemCount = 0
        lastDeclaredNames = []
        lastDiagnostics = []
        cachedCompleteProgram = nil
        cachedCompleteSourceBytes = -1
        latestProgram = nil
    }

    public func append(_ chunk: String) -> StreamingStep {
        let start = ContinuousClock.now
        if chunk.isEmpty {
            let elapsed = start.duration(to: .now)
            return .unchanged(currentProgress(hasIncompleteTail: lastCompletePrefixBytes < buffer.utf8.count, elapsed: elapsed))
        }
        buffer.append(chunk)
        let totalBytes = buffer.utf8.count
        if totalBytes > (1 << 20) {
            return .failed([Diagnostic(code: .unsupportedSyntax, position: .unknown, item: "source is too large")])
        }
        let crossedBoundary = scanner.feed(chunk)
        guard crossedBoundary else {
            let elapsed = start.duration(to: .now)
            return .unchanged(currentProgress(hasIncompleteTail: true, elapsed: elapsed))
        }
        let source = buffer
        guard let snapshot = onCompilationStack({ parseStreamingSnapshot(source: source) }) else {
            return .unchanged(currentProgress(hasIncompleteTail: true, elapsed: start.duration(to: .now)))
        }
        if !snapshot.hardDiagnostics.isEmpty {
            return .failed(snapshot.hardDiagnostics)
        }
        if snapshot.completePrefixEndOffset <= lastCompletePrefixBytes {
            let elapsed = start.duration(to: .now)
            return .unchanged(currentProgress(hasIncompleteTail: snapshot.hasIncompleteTail, elapsed: elapsed))
        }
        lastCompletePrefixBytes = snapshot.completePrefixEndOffset
        lastItemCount = snapshot.completeItemCount
        lastDeclaredNames = snapshot.declaredTopLevelNames

        let compilation = compilePrefix(snapshot.completePrefixSource)
        switch compilation {
        case .compiled(let program):
            lastCompiledPrefixBytes = snapshot.completePrefixEndOffset
            lastDiagnostics = []
            if !snapshot.hasIncompleteTail {
                cachedCompleteProgram = program
                cachedCompleteSourceBytes = totalBytes
            }
            if snapshot.hasCompleteContentView {
                latestProgram = program
                let elapsed = start.duration(to: .now)
                return .ready(program, currentProgress(hasIncompleteTail: snapshot.hasIncompleteTail, elapsed: elapsed))
            }
            let elapsed = start.duration(to: .now)
            return .progress(currentProgress(hasIncompleteTail: snapshot.hasIncompleteTail, elapsed: elapsed))
        case .rejected(let diagnostics):
            lastDiagnostics = diagnostics
            let elapsed = start.duration(to: .now)
            return .progress(currentProgress(hasIncompleteTail: snapshot.hasIncompleteTail, elapsed: elapsed))
        }
    }

    public func finish() -> CompileResult {
        if let cachedCompleteProgram, cachedCompleteSourceBytes == buffer.utf8.count, !buffer.isEmpty {
            return .compiled(cachedCompleteProgram)
        }
        let result = compilePrefix(buffer)
        if case .compiled(let program) = result {
            latestProgram = program
            cachedCompleteProgram = program
            cachedCompleteSourceBytes = buffer.utf8.count
        }
        return result
    }

    private func compilePrefix(_ text: String) -> CompileResult {
        if libraries.isEmpty {
            return compileProgram(source: text, system: system, platform: platform, manifest: manifest)
        }
        let files = libraries + [SourceFile(name: entryName, content: text, isLibrary: false)]
        return compileProgram(files: files, resources: resources, system: system, platform: platform, manifest: manifest)
    }

    private func currentProgress(hasIncompleteTail: Bool, elapsed: Duration) -> StreamingProgress {
        StreamingProgress(
            completeItemCount: lastItemCount,
            completePrefixBytes: lastCompletePrefixBytes,
            totalBytes: buffer.utf8.count,
            hasIncompleteTail: hasIncompleteTail,
            declaredNames: lastDeclaredNames,
            diagnostics: lastDiagnostics,
            elapsed: elapsed
        )
    }
}
