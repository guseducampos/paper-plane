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
    private var descriptorIndices: [ValueDescriptor: Int] = [:]
    private var globals: [ObjectIdentifier: Slots] = [:]
    private var globalAccessIndices: [ObjectIdentifier: Int] = [:]
    private var globalLayout = Layout.empty
    private var emittedExpressions = 0
    private var viewLayoutIndices: [ViewLayout: Int] = [:]

    private(set) var rawConstants: [Int] = []
    private(set) var strings: [String] = []
    private(set) var descriptors: [ValueDescriptor] = []
    private(set) var captureLayouts: [CaptureLayout] = []
    var rowCaptureComparisons: [RowCaptureComparison] = []
    var comparesClosures = false
    var stateShapes = StateShapeTable()
    var capturedShapes: [CapturedShapeKey: CapturedShapeEntry] = [:]
    var plainDeclarations: [ObjectIdentifier: Bool] = [:]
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
        let compiled = resolved.functions.map(compileFunction)
        let restored = resolved.lazyRowRestoredGlobals.map { variable in (slots: globalSlots(for: variable), layout: layouts.layout(of: variable.type)) }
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
            taskInvoker: resolved.taskInvoker.map(index(of:)),
            shapeInvoker: resolved.shapeInvoker.map(index(of:)),
            canvasInvoker: resolved.canvasInvoker.map(index(of:)),
            lazyRowInvoker: resolved.lazyRowInvoker.map(index(of:)),
            lazyRowRestoredRawSlots: restored.flatMap { $0.slots.raw..<($0.slots.raw + $0.layout.raw) },
            lazyRowRestoredRefSlots: restored.flatMap { $0.slots.ref..<($0.slots.ref + $0.layout.ref) },
            lazyRowCaptureComparisons: rowCaptureComparisons,
            closureCaptureComparisons: closureCaptureComparisons(),
            listEditOffsetsSlot: resolved.listEditOffsets.map { globalSlots(for: $0).ref },
            viewLayouts: viewLayouts,
            buttonAPIs: resolved.buttonAPIs,
            costlyViewAPIs: resolved.costlyViewAPIs,
            formRowGroupAPIs: resolved.formRowGroupAPIs,
            unavailableViewAPIs: resolved.unavailableViewAPIs,
            describedStates: stateShapes.states,
            nominalStateShapes: stateShapes.nominals
        )
    }

    var isOverExpressionBudget: Bool {
        emittedExpressions > maximumEmittedExpressions
    }

    var shouldAbandonEmission: Bool {
        isOverExpressionBudget || layouts.oversizedType != nil
    }

    private func compileFunction(_ function: FunctionDecl) -> FunctionCode {
        let diagnosticCount = diagnostics.count
        let expressionCount = emittedExpressions
        let captureLayoutCount = captureLayouts.count
        let comparisonCount = rowCaptureComparisons.count
        let emitter = FunctionEmitter(module: self, function: function)
        let code = emitter.compile()
        guard emitter.hasFarOrderedBranch else { return code }
        diagnostics.removeSubrange(diagnosticCount...)
        emittedExpressions = expressionCount
        captureLayouts.removeSubrange(captureLayoutCount...)
        rowCaptureComparisons.removeSubrange(comparisonCount...)
        return FunctionEmitter(module: self, function: function, fusesOrderedBranches: false).compile()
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
        if let existing = descriptorIndices[value] { return existing }
        let index = descriptors.count
        descriptors.append(value)
        descriptorIndices[value] = index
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
        case .structure(let declaration): structureDescriptor(declaration, type: type)
        case .enumeration(let declaration) where declaration.isExistentialError: existentialDescriptor(declaration, type: type)
        case .enumeration(let declaration): enumerationDescriptor(declaration, type: type)
        default: .int
        }
    }

    private func stride(of type: TypeRef) -> DescribedStride {
        let size = layouts.layout(of: type)
        return DescribedStride(raw: size.raw, ref: size.ref)
    }

    private func described(_ offset: Layout) -> DescribedStride {
        DescribedStride(raw: offset.raw, ref: offset.ref)
    }

    private func structureDescriptor(_ declaration: StructDecl, type: TypeRef) -> ValueDescriptor {
        let fields = declaration.fields.enumerated().map { index, field in
            DescribedField(label: field.name, descriptor: valueDescriptor(for: field.type), offset: described(layouts.fieldOffset(declaration, index)))
        }
        return .structure(name: declaration.printedName ?? declaration.name, fields: fields, stride: stride(of: type))
    }

    private func enumerationDescriptor(_ declaration: EnumDecl, type: TypeRef) -> ValueDescriptor {
        let cases = declaration.cases.map { enumCase in
            DescribedCase(name: enumCase.name, fields: enumCase.payload.enumerated().map { index, field in
                DescribedField(
                    label: field.label,
                    descriptor: valueDescriptor(for: field.type),
                    offset: described(layouts.payloadOffset(declaration, caseIndex: enumCase.index, field: index))
                )
            })
        }
        return .enumeration(cases: cases, stride: stride(of: type))
    }

    private func existentialDescriptor(_ declaration: EnumDecl, type: TypeRef) -> ValueDescriptor {
        .anyOf(declaration.cases.map { valueDescriptor(for: $0.payload.first?.type ?? .void) }, stride: stride(of: type))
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

    func viewLayout(api: Int, arguments: [ViewArgumentKind?], position: Int32 = 0) -> Int {
        let layout = ViewLayout(api: api, arguments: arguments, position: position)
        if let existing = viewLayoutIndices[layout] { return existing }
        viewLayouts.append(layout)
        viewLayoutIndices[layout] = viewLayouts.count - 1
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
