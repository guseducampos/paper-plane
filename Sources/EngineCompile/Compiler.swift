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

private let maximumEmittedExpressions = 1 << 20

final class ModuleCompiler {
    let resolved: ResolvedProgram
    let map: SourceMap
    let layouts: LayoutTable
    var diagnostics: [Diagnostic] = []

    private var functionIndices: [ObjectIdentifier: Int] = [:]
    private var rawConstantIndices: [Int: Int] = [:]
    private var stringIndices: [[UInt8]: Int] = [:]
    private var descriptorIndices: [ValueDescriptorKey: Int] = [:]
    private var globals: [ObjectIdentifier: Slots] = [:]
    private var globalAccessIndices: [ObjectIdentifier: Int] = [:]
    private var globalLayout = Layout.empty
    private var emittedExpressions = 0

    private(set) var rawConstants: [Int] = []
    private(set) var strings: [String] = []
    private(set) var descriptors: [ValueDescriptor] = []
    private(set) var captureLayouts: [CaptureLayout] = []
    private(set) var viewLayouts: [ViewLayout] = []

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
        if layouts.oversizedType != nil {
            report(.unsupportedType, at: 0, item: "a value in this program is too large")
        } else if isOverExpressionBudget {
            report(.unsupportedSyntax, at: 0, item: "this program expands to too much code")
        }
        return Program(
            functions: compiled,
            rawConstants: rawConstants,
            strings: strings,
            descriptors: descriptors,
            captureLayouts: captureLayouts,
            entry: functionIndices[ObjectIdentifier(resolved.main)] ?? 0,
            globalRawSlots: globalLayout.raw,
            globalRefSlots: globalLayout.ref,
            globalVariables: globalAccessIndices.count,
            rootView: resolved.rootView.map(index(of:)),
            actionInvoker: resolved.actionInvoker.map(index(of:)),
            rootSetup: resolved.rootSetup.map(index(of:)),
            viewLayouts: viewLayouts,
            buttonAPIs: resolved.buttonAPIs
        )
    }

    var isOverExpressionBudget: Bool {
        emittedExpressions > maximumEmittedExpressions
    }

    var shouldAbandonEmission: Bool {
        isOverExpressionBudget || layouts.oversizedType != nil
    }

    func countEmittedExpression() {
        emittedExpressions += 1
    }

    func report(_ code: DiagnosticCode, at position: Int32, item: String, alternative: String? = nil) {
        diagnostics.append(Diagnostic(code: code, position: map.position(atUTF8Offset: position), item: item, alternative: alternative))
    }

    func index(of function: FunctionDecl) -> Int {
        if let index = functionIndices[ObjectIdentifier(function)] { return index }
        report(.unsupportedSyntax, at: function.position, item: "call to \(function.name), which is not part of the program")
        return 0
    }

    func constant(_ value: Int) -> Int {
        if let existing = rawConstantIndices[value] { return existing }
        let index = rawConstants.count
        rawConstants.append(value)
        rawConstantIndices[value] = index
        return index
    }

    func string(_ value: String) -> Int {
        let bytes = Array(value.utf8)
        if let existing = stringIndices[bytes] { return existing }
        let index = strings.count
        strings.append(value)
        stringIndices[bytes] = index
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
        case .string, .substring, .character: .string
        case .uuid: .uuid
        case .date: .date
        case .array(let element), .sequence(.arraySlice, let element), .sequence(.set, let element), .sequence(.dictionaryKeys, let element),
             .sequence(.dictionaryValues, let element):
            .array(valueDescriptor(for: element))
        case .optional(let wrapped): .optional(valueDescriptor(for: wrapped))
        default: .int
        }
    }

    func typeName(of type: TypeRef) -> String {
        switch resolved.resolved(type) {
        case .structure(let declaration): declaration.name
        case .enumeration(let declaration): declaration.name
        default: "these"
        }
    }

    func captureLayout(rawSources: [UInt16], refSources: [UInt16]) -> Int {
        captureLayouts.append(CaptureLayout(rawSources: rawSources, refSources: refSources))
        return captureLayouts.count - 1
    }

    func viewLayout(api: Int, arguments: [ViewArgumentKind?]) -> Int {
        let layout = ViewLayout(api: api, arguments: arguments)
        if let existing = viewLayouts.firstIndex(of: layout) { return existing }
        viewLayouts.append(layout)
        return viewLayouts.count - 1
    }

    func globalAccessIndex(for variable: Variable) -> Int {
        let key = ObjectIdentifier(variable)
        if let existing = globalAccessIndices[key] { return existing }
        let index = globalAccessIndices.count
        globalAccessIndices[key] = index
        return index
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
