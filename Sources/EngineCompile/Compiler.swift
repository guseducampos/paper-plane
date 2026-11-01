import EngineBytecode
import EngineDiagnostics
import EngineIR

public struct Compilation {
    public let program: Program?
    public let diagnostics: [Diagnostic]
}

public func compile(_ resolved: ResolvedProgram, map: SourceMap) -> Compilation {
    let compiler = ModuleCompiler(resolved: resolved, map: map)
    let program = compiler.run()
    return Compilation(program: compiler.diagnostics.isEmpty ? program : nil, diagnostics: compiler.diagnostics)
}

final class ModuleCompiler {
    let resolved: ResolvedProgram
    let map: SourceMap
    let layouts: LayoutTable
    var diagnostics: [Diagnostic] = []

    private var functionIndices: [ObjectIdentifier: Int] = [:]
    private var rawConstantIndices: [Int: Int] = [:]
    private var stringIndices: [String: Int] = [:]
    private var descriptorIndices: [ValueDescriptorKey: Int] = [:]
    private var globals: [ObjectIdentifier: Slots] = [:]
    private var globalLayout = Layout.empty

    private(set) var rawConstants: [Int] = []
    private(set) var strings: [String] = []
    private(set) var descriptors: [ValueDescriptor] = []
    private(set) var captureLayouts: [CaptureLayout] = []

    init(resolved: ResolvedProgram, map: SourceMap) {
        self.resolved = resolved
        self.map = map
        layouts = LayoutTable(program: resolved)
    }

    func run() -> Program {
        for (index, function) in resolved.functions.enumerated() {
            functionIndices[ObjectIdentifier(function)] = index
        }
        let compiled = resolved.functions.map { FunctionEmitter(module: self, function: $0).compile() }
        return Program(
            functions: compiled,
            rawConstants: rawConstants,
            strings: strings,
            descriptors: descriptors,
            captureLayouts: captureLayouts,
            entry: functionIndices[ObjectIdentifier(resolved.main)] ?? 0,
            globalRawSlots: globalLayout.raw,
            globalRefSlots: globalLayout.ref
        )
    }

    func report(_ code: DiagnosticCode, at position: Int32, item: String) {
        diagnostics.append(Diagnostic(code: code, position: map.position(atUTF8Offset: position), item: item))
    }

    func index(of function: FunctionDecl) -> Int {
        functionIndices[ObjectIdentifier(function)] ?? 0
    }

    func constant(_ value: Int) -> Int {
        if let existing = rawConstantIndices[value] { return existing }
        let index = rawConstants.count
        rawConstants.append(value)
        rawConstantIndices[value] = index
        return index
    }

    func string(_ value: String) -> Int {
        if let existing = stringIndices[value] { return existing }
        let index = strings.count
        strings.append(value)
        stringIndices[value] = index
        return index
    }

    func descriptor(for type: TypeRef) -> Int {
        let value = valueDescriptor(for: type)
        let key = ValueDescriptorKey(value)
        if let existing = descriptorIndices[key] { return existing }
        let index = descriptors.count
        descriptors.append(value)
        descriptorIndices[key] = index
        return index
    }

    private func valueDescriptor(for type: TypeRef) -> ValueDescriptor {
        switch resolved.resolved(type) {
        case .double: .double
        case .bool: .bool
        case .string: .string
        case .array(let element): .array(valueDescriptor(for: element))
        case .optional(let wrapped): .optional(valueDescriptor(for: wrapped))
        default: .int
        }
    }

    func captureLayout(rawSources: [UInt16], refSources: [UInt16]) -> Int {
        captureLayouts.append(CaptureLayout(rawSources: rawSources, refSources: refSources))
        return captureLayouts.count - 1
    }

    func globalSlots(for variable: Variable) -> Slots {
        let key = ObjectIdentifier(variable)
        if let existing = globals[key] { return existing }
        let slots = Slots(raw: globalLayout.raw, ref: globalLayout.ref)
        globalLayout = globalLayout + layouts.layout(of: variable.type)
        globals[key] = slots
        return slots
    }
}

private struct ValueDescriptorKey: Hashable {
    let text: String

    init(_ descriptor: ValueDescriptor) {
        text = String(describing: descriptor)
    }
}
