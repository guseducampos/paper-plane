import EngineDiagnostics
import EngineIR
import EngineParse
import SwiftSyntax

struct ResolveAbort: Error {}

public struct LiteralURL: Sendable, Equatable {
    public let text: String
    public let offset: Int32
}

public struct Resolution {
    public let program: ResolvedProgram?
    public let diagnostics: [Diagnostic]
    public var literalURLs: [LiteralURL] = []
    public var capabilityNames: [LiteralCapabilityName] = []
}

public func resolve(_ parsed: ParsedSource, system: SystemVersion = .current, platform: TargetPlatform = .current, resourceModules: [String] = []) -> Resolution {
    let resolver = Resolver(parsed: parsed, system: system, platform: platform, resourceModules: resourceModules)
    let program = resolver.run(parsed)
    let diagnostics = resolver.diagnostics.sorted { ($0.file ?? "", $0.line, $0.column) < ($1.file ?? "", $1.line, $1.column) }
    return Resolution(program: diagnostics.isEmpty ? program : nil, diagnostics: diagnostics, literalURLs: resolver.literalURLs, capabilityNames: resolver.capabilityNames)
}

final class NominalMembers {
    var methods: [String: [FunctionDecl]] = [:]
    var computed: [String: FunctionDecl] = [:]
    var setters: [String: FunctionDecl] = [:]
    var initializers: [FunctionDecl] = []
    var hasExplicitInitializer = false
    var memberwiseInitializer: FunctionDecl?
    var staticProperties: [String: FunctionDecl] = [:]
    var staticMethods: [String: [FunctionDecl]] = [:]
    var genericMethods: [String: GenericFunctionTemplate] = [:]
}

final class Scope {
    let parent: Scope?
    var variables: [String: Variable] = [:]
    var selfVariable: Variable?
    var staticOwner: TypeRef?
    var aliases: [String: (pair: Variable, field: Int)] = [:]
    var valueAliases: [String: () throws -> Expr] = [:]
    var shorthandClosure: SyntaxIdentifier?

    init(parent: Scope?) {
        self.parent = parent
    }
}

enum NameLookup {
    case variable(Variable)
    case selfMember(Variable, TypeRef)
    case staticMember(TypeRef)
    case alias(Variable, Int)
    case valueAlias(() throws -> Expr)
    case misplacedMember(TypeRef, isStatic: Bool)
}

struct DeferredBody {
    let fileIndex: Int
    let run: () -> Void
}

enum DeferredCheck {
    case arithmetic(TypeRef, operatorName: String, position: Int32)
    case comparable(TypeRef, operatorName: String, position: Int32)
    case describable(TypeRef, position: Int32, value: Expr, owner: FunctionDecl)
    case describableInText(TypeRef, position: Int32, value: Expr, owner: FunctionDecl)
    case numericArgument(TypeRef, item: String, position: Int32)
    case containable(TypeRef, method: String, position: Int32)
    case equality(Expr, operatorName: String, position: Int32)
    case stringConvertible(TypeRef, position: Int32)
    case sendableGlobal(Variable, position: Int32)
    case constantArithmetic(ArithmeticOperator, Expr, Expr, position: Int32)
    case inferred(TypeRef, item: String, position: Int32)
    case hashableKey(TypeRef, item: String, position: Int32)
}

struct PendingStaticInitializer {
    let getter: FunctionDecl
    let storage: Variable
    let flag: Variable
    let value: ExprSyntax
    let scope: Scope
    let isAnnotated: Bool
}

struct PendingFieldDefault {
    let owner: StructDecl
    let field: StructField
    let value: ExprSyntax
    let isAnnotated: Bool
}

struct UnobservedRead {
    let item: String
    let found: StructDecl
    let function: FunctionDecl
    let position: Int32
}

struct PendingParameterDefault {
    let placeholder: Expr
    let value: ExprSyntax
    let type: TypeRef
    let owner: TypeRef?
    let fieldOwner: StructDecl?
    let function: FunctionDecl
    let isViewBuilder: Bool
}

struct LabeledJump {
    let label: String?
    let target: JumpTarget
    let isLoop: Bool
}

final class OptionalChainContext {
    let root: ExprSyntax?
    var links: [(base: Expr, binding: Variable)] = []

    init(root: ExprSyntax?) {
        self.root = root
    }
}

final class Resolver {
    let map: SourceMap
    let source: String.UTF8View
    let files: [ParsedFile]
    let rootFileIndex: [SyntaxIdentifier: Int]
    let fileScopes: [Scope]
    var fileImports: [Set<String>]
    let packageModuleNames: Set<String>
    var topLevelOrigins: [String: TopLevelOrigin] = [:]
    var publicNominals: Set<ObjectIdentifier> = []
    var isResolvingPublicDefault = false
    var privateProtocolFiles: [String: Int] = [:]
    let resourceModules: [String]
    var currentFileIndex = 0
    var anyFileImportsSwiftUI = false
    var anyFileImportsCharts = false
    var anyFileImportsCapabilities = false
    var privateTypesByFile: [Int: [String: TypeRef]] = [:]
    var typeFile: [ObjectIdentifier: Int] = [:]
    var privateTopLevelFunctionsByFile: [Int: [String: [FunctionDecl]]] = [:]
    var functionFile: [ObjectIdentifier: Int] = [:]
    var fieldFile: [ObjectIdentifier: Int] = [:]
    let solver = TypeSolver()
    var diagnostics: [Diagnostic] = []

    var structs: [String: StructDecl] = [:]
    var enums: [String: EnumDecl] = [:]
    var allStructs: [StructDecl] = []
    var allEnums: [EnumDecl] = []
    var nominals: [NominalSyntax] = []
    var nestedTypes: [ObjectIdentifier: [String: TypeRef]] = [:]
    var outerTypes: [ObjectIdentifier: TypeRef] = [:]
    var privateNestedTypes: Set<ObjectIdentifier> = []
    var nominalDeclarations: [ObjectIdentifier: DeclSyntax] = [:]
    var nominalTypesBySyntax: [SyntaxIdentifier: TypeRef] = [:]
    var declaredTypeNames: Set<String> = []
    var extensionConformances: [String: [ExtensionConformance]] = [:]
    var libraryExtensionMembers: [TypeRef: NominalMembers] = [:]
    var comparableDeclarations: [ObjectIdentifier: Int32] = [:]
    var programProtocols: [String: ProgramProtocol] = [:]
    var programProtocolsByExistential: [ObjectIdentifier: ProgramProtocol] = [:]
    var protocolConformances: [ObjectIdentifier: [String]] = [:]
    var orderingExtremes: [ObjectIdentifier: (minimum: FunctionDecl, maximum: FunctionDecl)] = [:]
    var mergedExtensionConformances: Set<SyntaxIdentifier> = []
    var genericDeclarations: [String: DeclSyntax] = [:]
    var specializationsByKey: [String: TypeRef] = [:]
    var specializationsBySyntax: [SyntaxIdentifier: [TypeRef]] = [:]
    var specializationParameters: [ObjectIdentifier: [String: TypeRef]] = [:]
    var archetypeSpecializations = 0
    var genericGlobalFunctions: [String: GenericFunctionTemplate] = [:]
    var functionSubstitutions: [String: TypeRef] = [:]
    var methodCallExpectation: TypeRef?
    var permittedAsciiValueNode: SyntaxIdentifier?
    var genericFunctionSpecializationCount = 0
    var placeholderFunctionSpecializationCount = 0
    var archetypes: Set<ObjectIdentifier> = []
    var archetypeKeys: [ObjectIdentifier: String] = [:]
    var archetypeConstraints: [ObjectIdentifier: String] = [:]
    var specializationKeys: [ObjectIdentifier: String] = [:]
    var genericSendableArguments: [(TypeRef, String, Int32)] = []
    var acceptsNewSpecializations = false
    var mixedViewDeclarations: [String: MixedViewDeclaration] = [:]
    var silentAbortPositions: [Int32] = []
    var lateViewSpecializations: [LateViewSpecialization] = []
    var specializationDepth = 0
    var specializationLimitReached = false
    var shapedNominals: Set<ObjectIdentifier> = []
    var declarationContext: TypeRef?
    var members: [ObjectIdentifier: NominalMembers] = [:]
    var globalFunctions: [String: [FunctionDecl]] = [:]
    var allFunctions: [FunctionDecl] = []
    var synthesizedEqualities: [FunctionDecl] = []

    let main: FunctionDecl
    let mainScope = Scope(parent: nil)
    var scope: Scope
    var currentFunction: FunctionDecl
    var jumps: [LabeledJump] = []
    var chain: OptionalChainContext?
    var resolvingAssignmentTarget = false
    var coderSettingTarget: Int32?
    var deferredChecks: [DeferredCheck] = []
    var deferredBodies: [DeferredBody] = []
    var initializerSelf: Variable?
    var signatures: JournaledSet<String> = []
    var pendingFieldDefaults: [PendingFieldDefault] = []
    var focusStateFields: [(field: StructField, position: Int32)] = []
    var storedSettings: [String: StoredSettingDeclaration] = [:]
    var dragGestureValueStorage: StructDecl?
    var spatialTapGestureValueStorage: StructDecl?
    var graphicsContextStorage: StructDecl?
    var canvasClosures: [(FunctionDecl, Int32)] = []
    var internalBindingLocals: JournaledSet<ObjectIdentifier> = []
    var chainBases: JournaledDictionary<ObjectIdentifier, Expr> = [:]
    var deferredInitializations: [String: Variable] = [:]
    var inoutAppliers: JournaledDictionary<TypeRef, FunctionDecl> = [:]
    var mapResultHint: TypeRef?
    var topLevelVariableNames: Set<String> = []
    var topLevelBindings: [String: PatternBindingSyntax] = [:]
    var lateFieldDefaults: [PendingFieldDefault] = []
    var postponesFieldDefaultsReadingGlobals = true
    var lateStaticInitializers: [PendingStaticInitializer] = []
    var setterNames: Set<String> = []
    var observerOldValues: [ObjectIdentifier: PropertyObservers] = [:]
    var customStyleStructs: [ObjectIdentifier: CustomStyleKind] = [:]
    var customStylePositions: [ObjectIdentifier: Int32] = [:]
    var viewModifierStructs: [ObjectIdentifier: Int32] = [:]
    var viewBranchDepth = 0
    var viewExtensionMethods: [String: [FunctionDecl]] = [:]
    var viewExtensionSelf: Variable?
    var receivedViewReads: JournaledDictionary<ObjectIdentifier, (positions: Set<Int32>, position: Int32, isInBranch: Bool)> = [:]
    var receivedViewVariables: [(variable: Variable, owner: String)] = []
    var viewsCreatedInBuilders: JournaledDictionary<ObjectIdentifier, [ReachedView]> = [:]
    var styleConfigurations: [CustomStyleKind: StructDecl] = [:]
    var styleShortcuts: [CustomStyleKind: [String: StructDecl]] = [:]
    var loadedImageVariables: JournaledSet<ObjectIdentifier> = []
    var loadedImageScopeDepth = 0
    var loadedImagePartReads = 0
    var lazyContentDepth = 0
    var loadedImageStructure: StructDecl?
    var speculationBudget = maximumSpeculationsPerUnit
    var speculationsLeftInTheProgram = maximumSpeculationsPerProgram
    var activeSpeculations = 0
    var expressionDepth = 0
    var syntheticPosition: Int32?
    var typeDepth = 0
    var currentCasePosition: Int32 = 0
    var importsSwiftUI = false
    var importsCharts = false
    var importsCapabilities = false
    var pendingPatternBindings: [String: Variable] = [:]
    var labelPatternBindings: [String: Variable] = [:]
    var isBuildingChart = false
    var formattedKeyLiteral: SyntaxIdentifier?
    var isProbingValues = false
    var isReadingViewHelper = false
    var viewArgumentContext: (owner: String, label: String?)? = nil
    var viewHelpers: [FunctionDecl] = []
    var nonEscapingParameters: JournaledSet<ObjectIdentifier> = []
    var helpersInsideButtons: [(helper: FunctionDecl, position: Int32)] = []
    var valueProbeResults: [ValueProbeKey: Bool] = [:]
    var viewDepth = 0
    var isInsideButton = false
    var isInsideLinkLabel = false
    var isInsideLinkSelectionList = false
    var linkSelectionListSyntax: SyntaxIdentifier?
    var fieldDefaultOwner: StructDecl?
    var isBuildingView = false
    var closureSyntaxes: JournaledDictionary<ObjectIdentifier, ClosureExprSyntax> = [:]
    var nextViewSite = 0
    var closureCaptureEqualityMarked = false
    var plainViewFunction: FunctionDecl?
    var viewBodyFunctions: Set<ObjectIdentifier> = []
    var viewLocalCaptureKeys: Set<ViewLocalCapture> = []
    var viewBuilderVariables: [ObjectIdentifier: Variable] = [:]
    var viewLocalCaptures: [(variable: Variable, position: Int32)] = []
    var rootSetup: FunctionDecl?
    var viewStructs: [ObjectIdentifier: Int32] = [:]
    var identifiableStructs: [ObjectIdentifier: Int32] = [:]
    var identifiableAccess: [ObjectIdentifier: AccessRank] = [:]
    var classOwners: [ObjectIdentifier: StructDecl] = [:]
    var bindableLocals: JournaledSet<ObjectIdentifier> = []
    var fieldPositions: [ObjectIdentifier: Int32] = [:]
    var identifiableEnums: [ObjectIdentifier: Int32] = [:]
    var enumRawTypes: [ObjectIdentifier: TypeRef] = [:]
    var caseIterableEnums: [ObjectIdentifier: Int32] = [:]
    var enumsWithUnreadRawType: Set<ObjectIdentifier> = []
    var equatableDeclarations: [ObjectIdentifier: EquatableDeclaration] = [:]
    var caseIndexFunctions: [ObjectIdentifier: FunctionDecl] = [:]
    var computedAccess: [ObjectIdentifier: AccessRank] = [:]
    var synthesizedRawValues: Set<ObjectIdentifier> = []
    var synthesizedRawInitializers: [ObjectIdentifier: FunctionDecl] = [:]
    var allCasesFunctions: [ObjectIdentifier: FunctionDecl] = [:]
    var statementNesting = 0
    var unobservedGlobalReads: JournaledDictionary<ObjectIdentifier, UnobservedRead> = [:]
    var unobservedDefaultReads: [(item: String, found: StructDecl, position: Int32)] = []
    var defaultValueRoots: [Expr] = []
    var fieldDefaultRoots: [Expr] = []
    var defaultValuePosition: Int32?
    var defaultValueFunction: FunctionDecl?
    var staticFlagDeclarations: [Stmt] = []
    var staticFunctionOwners: JournaledDictionary<ObjectIdentifier, TypeRef> = [:]
    var pairStructures: [TypeRef: StructDecl] = [:]
    var keyValuePairStructures: [TypeRef: StructDecl] = [:]
    var tupleResultStructures: [String: StructDecl] = [:]
    var tupleStructureIDs: Set<ObjectIdentifier> = []
    var structuresKeptAliveForTheirIdentifiers: [StructDecl] = []
    var dictionaryReads: JournaledDictionary<ObjectIdentifier, DictionaryRead> = [:]
    var foundationDates: FoundationDateTypes?
    var geometryTypes: GeometryTypes?
    var scrollReaderTypes: ScrollReaderTypes?
    var erasedThunks: Set<ObjectIdentifier> = []
    var erasedViewParameters: JournaledDictionary<ObjectIdentifier, [String: StructDecl]> = [:]
    var erasedCalleeThunks: JournaledDictionary<ObjectIdentifier, [StructDecl]> = [:]
    var emptyViewFixedThunks: [ObjectIdentifier: StructDecl] = [:]
    var declaringEmptyViewSpecialization: StructDecl?
    var openedSomeViewThunks: [StructDecl] = []
    var viewBuilderParameters: JournaledSet<ObjectIdentifier> = []
    var viewBuilderFields: [ObjectIdentifier: Set<String>] = [:]
    var isResolvingDelegatingInitializer = false
    var viewThunkFunctions: JournaledSet<ObjectIdentifier> = []
    var functionSpecializationKeys: JournaledDictionary<ObjectIdentifier, (GenericFunctionTemplate, String)> = [:]
    var discardedFunctions: [FunctionDecl] = []
    var discardedNominalTypes: [TypeRef] = []
    var persistentFunctions: Set<ObjectIdentifier> = []
    var preresolvedArguments: [SyntaxIdentifier: Expr] = [:]
    var escapingRowPositions: [Int32] = []
    var lazyRowCandidates: [LazyRowCandidate] = []
    var editedRowExpressions: JournaledSet<ObjectIdentifier> = []
    var forEachRowSites: [LazyRowCandidate] = []
    var deferredStatementBodies: [[Stmt]] = []
    var escapingClosures: [FunctionDecl] = []
    var nextClosureEscapes = false
    var isResolvingParameterType = false
    var lastRowIdentityKind = 0
    var enumIdentityKinds: [ObjectIdentifier: Int] = [:]
    var pathStructure: StructDecl?
    var shapeStructs: [ObjectIdentifier: Int32] = [:]
    var foundationJSON: FoundationJSONTypes?
    var foundationNetwork: FoundationNetworkTypes?
    var capabilityTypes: CapabilityTypes?
    var foundationJSONEncoding: FoundationJSONEncodingTypes?
    var usesJSONEncodeTape = false
    var freshCoderLocals: [ObjectIdentifier: (variable: Variable, scope: Scope)] = [:]
    var usedCoderLocals: Set<ObjectIdentifier> = []
    var coderLocalsUsedBeforeTarget: Set<ObjectIdentifier> = []
    var encodeFunctions: [ObjectIdentifier: FunctionDecl] = [:]
    var encodablePlans: [ObjectIdentifier: EncodablePlan] = [:]
    var encodableStructDeclarations: [(StructDecl, Int32)] = []
    var encodableEnumDeclarations: [(EnumDecl, Int32)] = []
    var codingKeyEnumDeclarations: [(EnumDecl, Int32)] = []
    var usesNetwork = false
    var literalURLs: [LiteralURL] = []
    var capabilityNames: [LiteralCapabilityName] = []
    var usesJSONTape = false
    var decodeFunctions: [ObjectIdentifier: FunctionDecl] = [:]
    var decodablePlans: [ObjectIdentifier: DecodablePlan] = [:]
    var decodableEnumPlans: [ObjectIdentifier: DecodableEnumPlan] = [:]
    var decodableStructDeclarations: [(StructDecl, Int32)] = []
    var decodableEnumDeclarations: [(EnumDecl, Int32)] = []
    var codingKeyEnums: Set<ObjectIdentifier> = []
    var pairStructureIDs: Set<ObjectIdentifier> = []
    var enumeratedSequences: [ObjectIdentifier: StructDecl] = [:]
    var enumeratedSequenceIDs: Set<ObjectIdentifier> = []
    var pendingStaticInitializers: [PendingStaticInitializer] = []
    var lazyStaticCells: Set<ObjectIdentifier> = []
    var lazyRowRestoredGlobals: [Variable] = []
    var enumDeclarations: [ObjectIdentifier: EnumDeclaration] = [:]
    var pendingLabel: String?
    var defaultValueOwner: TypeRef?
    var voidBranchingClosures: Set<SyntaxIdentifier> = []
    var pendingParameterDefaults: [PendingParameterDefault] = []
    var anyErrorDeclaration: EnumDecl?
    var mainActorFunctions: JournaledSet<ObjectIdentifier> = []
    var awaitContexts: [FunctionDecl] = []
    var usesTasks = false
    var usesTopLevelAwait = false
    var topLevelAwaitPosition: Int32?
    var taskHandleDeclaration: StructDecl?
    var pendingClosureEffects: ClosureEffects?
    var rootViewExists = false
    var isResolvingTopLevelStatements = false
    var cancellationErrorDeclaration: StructDecl?
    var errorRegisters: ErrorRegisters?
    var errorContexts: [ErrorContext] = []
    var localizedErrorTypes: Set<ObjectIdentifier> = []
    var localizedDescriptionUses: [LocalizedDescriptionUse] = []
    var errorCodeFunctions: [ObjectIdentifier: ErrorCodeFunction] = [:]
    var timerPublisherStorage: StructDecl?
    var timerProperties: [TimerProperty] = []
    var receivedTimerKeys: [Int] = []
    var rootViewCreations: Set<Int32> = []
    var actionClosures: Set<SyntaxIdentifier> = []
    var synchronousClosures: Set<SyntaxIdentifier> = []
    var isMakingRootInstance = false
    var errorDescriptions: [ErrorDescriptionUse] = []
    var catchOrigins: [ObjectIdentifier: CatchOrigin] = [:]
    var resolvedDefaultValues: [Expr] = []
    var navigation: NavigationEnvironment?
    var selection: SelectionEnvironment?
    var presentation: PresentationEnvironment?
    var splitColumnContext: SplitColumnContext?
    var innermostStackHasPath = false
    var nextPickerIdentity = 0
    var usesSelection = false
    var lexicalNavigationStacks = 0
    var navigationListFlag: Variable?
    var listEditingPendingOffsets: Variable?
    var computedBindingSubstitutes: [SyntaxIdentifier: () -> Expr] = [:]
    var activeComputedCommit: Variable?
    var activeComputedRead: (() -> Variable)?
    let system: SystemVersion
    let platform: TargetPlatform

    init(parsed: ParsedSource, system: SystemVersion, platform: TargetPlatform = .current, resourceModules: [String] = []) {
        self.resourceModules = resourceModules
        self.system = system
        self.platform = platform
        self.map = parsed.map
        self.source = parsed.source.utf8
        self.files = parsed.files
        if parsed.files.count > 1 {
            var roots: [SyntaxIdentifier: Int] = [:]
            roots.reserveCapacity(parsed.files.count)
            for (index, file) in parsed.files.enumerated() {
                roots[Syntax(file.tree).id] = index
            }
            self.rootFileIndex = roots
            let rootScope = self.mainScope
            self.fileScopes = parsed.files.map { _ in Scope(parent: rootScope) }
        } else {
            self.rootFileIndex = [:]
            self.fileScopes = [mainScope]
        }
        self.fileImports = Array(repeating: [], count: max(parsed.files.count, 1))
        self.packageModuleNames = Set(parsed.files.compactMap(\.module))
        main = FunctionDecl(name: "main", position: 0)
        scope = mainScope
        currentFunction = main
        allFunctions.append(main)
    }

    var currentFile: ParsedFile {
        files[currentFileIndex]
    }

    var currentFileScope: Scope {
        fileScopes[currentFileIndex]
    }

    func fileIndex(of node: some SyntaxProtocol) -> Int {
        guard files.count > 1 else { return 0 }
        return rootFileIndex[node.root.id] ?? currentFileIndex
    }

    func withFileContext<T>(_ index: Int, _ body: () throws -> T) rethrows -> T {
        guard files.count > 1 else { return try body() }
        let savedIndex = currentFileIndex
        let savedSwiftUI = importsSwiftUI
        let savedCharts = importsCharts
        let savedCapabilities = importsCapabilities
        currentFileIndex = index
        let imported = fileImports[index]
        importsSwiftUI = imported.contains("SwiftUI")
        importsCharts = imported.contains(chartsModule)
        importsCapabilities = imported.contains(capabilityModuleName)
        defer {
            currentFileIndex = savedIndex
            importsSwiftUI = savedSwiftUI
            importsCharts = savedCharts
            importsCapabilities = savedCapabilities
        }
        return try body()
    }

    func enqueueDeferredBody(_ run: @escaping () -> Void) {
        deferredBodies.append(DeferredBody(fileIndex: currentFileIndex, run: run))
    }

    func visibleGlobalFunctions(_ name: String) -> [FunctionDecl]? {
        if files.count <= 1 {
            return globalFunctions[name]
        }
        let local = privateTopLevelFunctionsByFile[currentFileIndex]?[name]
        let shared = visibleSharedGlobalFunctions(name)
        if let local, let shared { return local + shared }
        return local ?? shared
    }

    func run(_ parsed: ParsedSource) -> ResolvedProgram? {
        findSwiftUIImports(in: files)
        usesSelection = anyFileImportsSwiftUI && programUsesSelection
        collectModuleOrigins(files)
        collectPrivateProtocols(files)
        collectDeclarations(files)
        _ = anyError
        if anyFileImportsCapabilities {
            _ = capabilities
        }
        let rootView = makeRootView()
        rootViewExists = rootView != nil
        let actionInvoker = rootView == nil ? nil : makeActionInvoker()
        isResolvingTopLevelStatements = true
        var topLevel: [Stmt] = []
        for (index, file) in files.enumerated() {
            withFileContext(index) {
                scope = currentFileScope
                topLevel.append(contentsOf: statements(file.tree.statements, isTopLevel: true))
            }
        }
        scope = mainScope
        isResolvingTopLevelStatements = false
        resolveFieldDefaultsReadingGlobals()
        main.body = staticFlagDeclarations + topLevel
        var index = 0
        while index < deferredBodies.count || !pendingParameterDefaults.isEmpty {
            speculationBudget = maximumSpeculationsPerUnit
            resolveParameterDefaults()
            guard index < deferredBodies.count else { continue }
            let body = deferredBodies[index]
            index += 1
            withFileContext(body.fileIndex) {
                body.run()
            }
        }
        checkGenericSendableArguments()
        checkPublicSignatures()
        checkStandardWitnessAccess()
        reportSilentAborts()
        rejectRecursiveViewHelpers()
        rejectStatefulViewsInButtonStyles()
        checkShapeStructs()
        let shapeInvoker = makeShapeInvoker()
        checkCanvasClosures()
        let canvasInvoker = makeCanvasInvoker()
        checkReceivedViewReads()
        checkViewLocalCaptures()
        finishNavigation()
        finishListEditing()
        let taskInvoker = makeTaskInvoker()
        finishTasks()
        finishTimers()
        finishJSON()
        finishJSONEncoding()
        finishErrors()
        finishSelection()
        finishPresentations(rootView: rootView, eachPass: navigationPassReset)
        resetNavigationEachRender(rootView: rootView)
        allFunctions += synthesizedEqualities
        rejectBindingsUsedAsValues(in: allFunctions)
        rejectUnobservedGlobalsReachableFromViews(rootViewExists: rootView != nil)
        finishInoutFunctions()
        finishPropertyObservers()
        rejectRowsReadingAVarChangedLater()
        let lazyRowInvoker = makeLazyRows()
        let hasRootView = rootView != nil
        var resolved = ResolvedProgram(main: main, functions: allFunctions + (geometryTypes?.functions ?? []), typeBindings: solver.bindings, rootView: rootView, actionInvoker: actionInvoker, rootSetup: rootSetup, taskInvoker: taskInvoker, shapeInvoker: shapeInvoker, canvasInvoker: canvasInvoker, lazyRowInvoker: lazyRowInvoker, lazyRowRestoredGlobals: lazyRowRestoredGlobals, buttonAPIs: hasRootView ? swiftUIButtonAPIs : [], costlyViewAPIs: hasRootView ? swiftUICostlyViewAPIs : [], formRowGroupAPIs: hasRootView ? formRowGroupAPIs : [], unavailableViewAPIs: hasRootView && platform == .macOS ? swiftUIUnavailableViewAPIs : [], errorRegisters: errorRegisters.map { ($0.flag, $0.value) })
        resolved.listEditOffsets = listEditingPendingOffsets
        return resolved
    }

    func report(_ code: DiagnosticCode, at position: Int32, item: String, alternative: String? = nil) {
        diagnostics.append(
            Diagnostic(code: code, position: map.position(atUTF8Offset: position), item: item, alternative: alternative)
        )
    }

    func reportOnce(_ code: DiagnosticCode, at position: Int32, item: String, alternative: String? = nil) {
        let diagnostic = Diagnostic(code: code, position: map.position(atUTF8Offset: position), item: item, alternative: alternative)
        guard !diagnostics.contains(diagnostic) else { return }
        diagnostics.append(diagnostic)
    }

    func failure(_ code: DiagnosticCode, at position: Int32, item: String, alternative: String? = nil) -> ResolveAbort {
        report(code, at: position, item: item, alternative: alternative)
        return ResolveAbort()
    }

    func position(of node: some SyntaxProtocol) -> Int32 {
        if let syntheticPosition { return syntheticPosition }
        let local = Int32(node.positionAfterSkippingLeadingTrivia.utf8Offset)
        guard files.count > 1 else { return local }
        return files[fileIndex(of: node)].baseOffset + local
    }

    func text(of node: some SyntaxProtocol) -> String {
        if syntheticPosition != nil { return node.trimmedDescription }
        let bytes = files.count > 1 ? files[fileIndex(of: node)].source.utf8 : source
        let start = node.positionAfterSkippingLeadingTrivia.utf8Offset
        let end = node.endPositionBeforeTrailingTrivia.utf8Offset
        guard start <= end, end <= bytes.count else { return node.trimmedDescription }
        let range = bytes.index(bytes.startIndex, offsetBy: start)..<bytes.index(bytes.startIndex, offsetBy: end)
        return String(bytes[range]) ?? node.trimmedDescription
    }

    func withScope<T>(_ body: () throws -> T) rethrows -> T {
        let outer = scope
        scope = Scope(parent: outer)
        defer { scope = outer }
        return try body()
    }

    func inScope<T>(_ other: Scope, _ body: () throws -> T) rethrows -> T {
        let current = scope
        scope = other
        defer { scope = current }
        return try body()
    }

    func declare(_ variable: Variable, at position: Int32) {
        let isFileScope = scope === mainScope || scope === currentFileScope
        if variable.name != "_", scope.variables[variable.name] != nil || (isFileScope && visibleGlobalFunctions(variable.name) != nil) {
            report(.ambiguous, at: position, item: "invalid redeclaration of '\(variable.name)'")
        }
        variable.isFileScope = isFileScope
        scope.variables[variable.name] = variable
    }

    func lookup(_ name: String) -> NameLookup? {
        var current: Scope? = scope
        while let candidate = current {
            if let variable = candidate.variables[name], candidate !== mainScope || !isHiddenTopLevelName(name) {
                return .variable(variable)
            }
            if let alias = candidate.aliases[name] {
                return .alias(alias.pair, alias.field)
            }
            if let alias = candidate.valueAliases[name] {
                return .valueAlias(alias)
            }
            if let selfVariable = candidate.selfVariable, hasMember(name, on: selfVariable.type) {
                return .selfMember(selfVariable, selfVariable.type)
            }
            if let selfVariable = candidate.selfVariable, selfVariable === initializerSelf, isStateStorageName(name, of: selfVariable.type) {
                return .selfMember(selfVariable, selfVariable.type)
            }
            if let selfVariable = candidate.selfVariable, hasTypeMember(name, on: selfVariable.type) {
                return .misplacedMember(selfVariable.type, isStatic: true)
            }
            if let owner = candidate.staticOwner, hasTypeMember(name, on: owner) {
                return .staticMember(owner)
            }
            if let owner = candidate.staticOwner, hasMember(name, on: owner) {
                return .misplacedMember(owner, isStatic: false)
            }
            current = candidate.parent
        }
        return nil
    }

    func scopeDeclaring(_ name: String) -> Scope? {
        var current: Scope? = scope
        while let candidate = current {
            if candidate.variables[name] != nil || candidate.aliases[name] != nil || candidate.valueAliases[name] != nil {
                return candidate
            }
            current = candidate.parent
        }
        return nil
    }

    func hasTypeMember(_ name: String, on type: TypeRef) -> Bool {
        hasStaticMember(name, on: type) || isEnumCase(name, of: type)
    }

    func hasStaticMember(_ name: String, on type: TypeRef) -> Bool {
        guard let table = membersTable(of: type) else { return false }
        return table.staticProperties[name] != nil || table.staticMethods[name] != nil
    }

    func enclosingNominalType() -> TypeRef? {
        var current: Scope? = scope
        while let candidate = current {
            if let owner = candidate.staticOwner { return owner }
            if let selfVariable = candidate.selfVariable { return selfVariable.type }
            current = candidate.parent
        }
        return nil
    }

    func enclosingSelf(withMember name: String) -> Variable? {
        var current: Scope? = scope
        while let candidate = current {
            if let selfVariable = candidate.selfVariable, hasMember(name, on: selfVariable.type) {
                return selfVariable
            }
            current = candidate.parent
        }
        return nil
    }

    func hasMember(_ name: String, on type: TypeRef) -> Bool {
        hasOwnMember(name, on: type) || hasProtocolMember(name, on: type)
    }

    func hasOwnMember(_ name: String, on type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .structure(let declaration):
            if declaration.fields.contains(where: { $0.name == name }) { return true }
            guard let table = members[ObjectIdentifier(declaration)] else { return false }
            return table.methods[name] != nil || table.computed[name] != nil || table.genericMethods[name] != nil
        case .enumeration(let declaration):
            guard let table = members[ObjectIdentifier(declaration)] else { return false }
            return table.methods[name] != nil || table.computed[name] != nil || table.genericMethods[name] != nil
        default:
            guard let table = membersTable(of: type) else { return false }
            return table.methods[name] != nil || table.computed[name] != nil
        }
    }

    func membersTable(of type: TypeRef) -> NominalMembers? {
        switch solver.shallow(type) {
        case .structure(let declaration): members[ObjectIdentifier(declaration)]
        case .enumeration(let declaration): members[ObjectIdentifier(declaration)]
        case let other: libraryExtensionMembers.isEmpty ? nil : libraryExtensionMembers[other]
        }
    }

    func recordUse(of variable: Variable) {
        recordObserverOldValueUse(variable)
        if freshCoderLocals[ObjectIdentifier(variable)] != nil {
            usedCoderLocals.insert(ObjectIdentifier(variable))
        }
        if !escapingClosures.isEmpty, nonEscapingParameters.contains(ObjectIdentifier(variable)),
           let closure = escapingClosures.first(where: { !isDeclared(variable, inside: $0) }) {
            report(.typeMismatch, at: closure.position, item: "escaping closure captures non-escaping parameter \(variable.name)", alternative: "mark the parameter @escaping, as in \(variable.name): @escaping () -> Void")
        }
        if let rowPosition = escapingRowPositions.last, nonEscapingParameters.contains(ObjectIdentifier(variable)) {
            report(.typeMismatch, at: rowPosition, item: "non-escaping parameter \(variable.name) captured by ForEach's content, which escapes", alternative: "mark the parameter @escaping, as in \(variable.name): @escaping (Item) -> Row")
        }
        guard variable.owner !== currentFunction else {
            if variable.isFileScope, nonisolatedFieldDefaultOwner != nil {
                requireMainActorAccess(to: variable)
            }
            return
        }
        if variable.isFileScope {
            variable.isGlobal = true
            requireMainActorAccess(to: variable)
            rejectUnobservedGlobalReadInAView(variable)
            return
        }
        if variable.name == "self", variable.isMutable {
            report(.unsupportedSyntax, at: currentFunction.position, item: "closure capturing mutating self")
            return
        }
        variable.isCaptured = true
        if variable.isMutable {
            variable.isBoxed = true
        }
        var function: FunctionDecl? = currentFunction
        while let current = function, current !== variable.owner {
            if !current.captures.contains(where: { $0 === variable }) {
                current.captures.append(variable)
            }
            function = current.parent
        }
    }

    private func requireMainActorAccess(to variable: Variable) {
        var function = currentFunction
        while let parent = function.parent {
            function = parent
        }
        let nonisolatedOwner = nonisolatedFieldDefaultOwner
        guard function !== main || nonisolatedOwner != nil else { return }
        let reader = nonisolatedOwner.map { "a stored property default of \($0.name)" } ?? function.name
        if variable.isMutable {
            report(
                .actorIsolation,
                at: nonisolatedOwner == nil ? currentFunction.position : (defaultValuePosition ?? currentFunction.position),
                item: "'\(variable.name)' is main actor-isolated and cannot be used from \(reader)",
                alternative: "pass it as a parameter"
            )
        } else if nonisolatedOwner != nil || !isMainActorContext(currentFunction) {
            deferredChecks.append(.sendableGlobal(variable, position: currentFunction.position))
        }
    }

    private var nonisolatedFieldDefaultOwner: StructDecl? {
        guard let owner = fieldDefaultOwner, viewStructs[ObjectIdentifier(owner)] == nil,
              classOwner(of: .structure(owner))?.isMainActor != true else { return nil }
        return owner
    }

    func isSendableArgument(_ type: TypeRef) -> Bool {
        var visited: Set<TypeRef> = []
        return isSendable(type, visited: &visited)
    }

    private func isSendable(_ type: TypeRef, visited: inout Set<TypeRef>) -> Bool {
        let resolved = solver.shallow(type)
        guard visited.insert(resolved).inserted else { return true }
        switch resolved {
        case .array(let element):
            return isSendable(element, visited: &visited)
        case .optional(let wrapped):
            return isSendable(wrapped, visited: &visited)
        case .function:
            return false
        case .structure(let structure) where archetypes.contains(ObjectIdentifier(structure)):
            let constraint = archetypeConstraints[ObjectIdentifier(structure)]
            return constraint == "Sendable" || constraint.flatMap { programProtocols[$0]?.isSendable } == true
        case .structure(let structure) where structure.isClass:
            return structure.isMainActor
        case .structure(let structure):
            return structure.fields.allSatisfy { isSendable($0.type, visited: &visited) }
        case .enumeration(let enumeration) where enumeration.isProtocolExistential:
            return programProtocolsByExistential[ObjectIdentifier(enumeration)]?.isSendable == true
        case .enumeration(let enumeration):
            return enumeration.cases.allSatisfy { enumCase in
                enumCase.payload.allSatisfy { isSendable($0.type, visited: &visited) }
            }
        default:
            return true
        }
    }

    func initialValue(_ syntax: ExprSyntax, of name: String, declared type: TypeRef, isAnnotated: Bool) throws -> Expr {
        guard !isAnnotated, !solver.isUnresolved(type) else {
            return try coerce(try expression(syntax, expected: type), to: type, syntax: syntax)
        }
        let start = solver.variableCount
        let value = try expression(syntax, expected: nil)
        solver.applyLiteralDefaults(from: start)
        if solver.isUnresolved(value.type) && !solver.isPoisoned(value.type) {
            throw failure(.ambiguous, at: position(of: syntax), item: "the type of '\(name)' cannot be inferred from its value", alternative: "add a type annotation")
        }
        let assumed = solver.describe(type)
        guard solver.unify(value.type, type) else {
            throw failure(
                .ambiguous,
                at: position(of: syntax),
                item: "'\(name)' is \(solver.describe(value.type)) but is read as \(assumed) before its type is inferred",
                alternative: "add a type annotation"
            )
        }
        return value
    }

    func finishStatement(typeVariablesFrom start: Int) {
        solver.applyLiteralDefaults(from: start)
        guard statementNesting == 0 else { return }
        let checks = deferredChecks
        deferredChecks = []
        for check in checks {
            run(check)
        }
    }

    private func run(_ check: DeferredCheck) {
        switch check {
        case .arithmetic(let type, let name, let position):
            let resolved = solver.shallow(type)
            let isValid = resolved == .int || resolved == .double || (name == "+" && (resolved == .string || resolved == .substring)) || (name == "+" && isArray(resolved))
            if name == "+", resolved == .swiftUIValue(textValueType) {
                report(.unsupportedMember, at: position, item: "'+' on Text", alternative: "interpolate one Text into another, as in Text(\"\\(Text(\"a\").bold()) b\")")
            } else if !isValid && !solver.isPoisoned(type) {
                report(.typeMismatch, at: position, item: "'\(name)' cannot be applied to \(solver.describe(type))")
            }
        case .comparable(let type, let name, let position):
            let resolved = solver.shallow(type)
            let isValid = resolved == .int || resolved == .double || resolved == .string || resolved == .substring || resolved == .character || resolved == .date
                || isDeclaredComparable(resolved)
            if resolved == .uuid {
                report(.unsupportedMember, at: position, item: "'\(name)' on UUID", alternative: "compare uuidString values, which order the same way")
            } else if !isValid && !solver.isPoisoned(type) {
                report(.typeMismatch, at: position, item: "'\(name)' cannot be applied to \(solver.describe(type))")
            }
        case .describableInText(let type, let position, let value, let owner) where isAnyError(type):
            errorDescriptions.append(ErrorDescriptionUse(position: position, isInText: true, value: value, owner: owner))
        case .describable(let type, let position, let value, let owner) where isAnyError(type):
            errorDescriptions.append(ErrorDescriptionUse(position: position, isInText: false, value: value, owner: owner))
        case .describableInText(let type, let position, _, _):
            if !isDescribable(type) || isComposite(type), !solver.isPoisoned(type) {
                report(
                    .unsupportedType,
                    at: position,
                    item: "interpolating \(solver.describe(type)) into Text",
                    alternative: isAnyError(type) ? "interpolate error.localizedDescription" : printingAlternative(type)
                )
            }
        case .describable(let type, let position, _, _):
            if !isDescribable(type) && !solver.isPoisoned(type) {
                report(
                    .unsupportedType,
                    at: position,
                    item: "printing \(solver.describe(type))",
                    alternative: printingAlternative(type)
                )
            }
        case .numericArgument(let type, let item, let position):
            let resolved = solver.shallow(type)
            if resolved != .int && resolved != .double && !solver.isPoisoned(type) {
                report(.typeMismatch, at: position, item: "\(item) requires Int or Double, got \(solver.describe(type))")
            }
        case .hashableKey(let type, let item, let position):
            checkHashableKey(type, owner: item, at: position)
        case .containable(let type, let method, let position):
            if let problem = equalityProblem(of: type, operatorName: method) {
                report(problem.code, at: position, item: "\(method) on [\(solver.describe(type))]: \(problem.item)", alternative: problem.alternative)
            }
        case .stringConvertible(let type, let position):
            let resolved = solver.shallow(type)
            let isValid = [.int, .double, .bool, .string, .substring, .character].contains(resolved)
            if !isValid && !solver.isPoisoned(type) {
                report(.typeMismatch, at: position, item: "String cannot be initialized from \(solver.describe(type))", alternative: stringConversionAlternative(resolved))
            }
        case .sendableGlobal(let variable, let position):
            var visited: Set<TypeRef> = []
            if !isSendable(variable.type, visited: &visited) {
                report(.actorIsolation, at: position, item: "'\(variable.name)' is not Sendable and cannot be used outside the main actor")
            }
        case .constantArithmetic(let name, let left, let right, let position):
            checkConstantArithmetic(name, left, right, at: position)
        case .equality(let comparison, let name, let position):
            checkEquality(comparison, operatorName: name, at: position)
        case .inferred(let type, let item, let position):
            if solver.isUnresolved(type) && !solver.isPoisoned(type) {
                report(.ambiguous, at: position, item: "cannot infer the type of \(item)")
            }
        }
    }

    private func checkConstantArithmetic(_ name: ArithmeticOperator, _ left: Expr, _ right: Expr, at position: Int32) {
        guard solver.shallow(left.type) == .int else { return }
        let divisor = constantInteger(right)
        if divisor == 0, name == .divide || name == .remainder {
            report(.invalidConstant, at: position, item: "division by zero")
            return
        }
        guard let value = constantInteger(left), let divisor else { return }
        if constantResult(name, value, divisor) == nil {
            report(.invalidConstant, at: position, item: "arithmetic operation overflows Int")
        }
    }

    private func constantInteger(_ value: Expr) -> Int? {
        switch value.kind {
        case .integerLiteral(let integer, _):
            return integer
        case .arithmetic(let name, let left, let right):
            guard let first = constantInteger(left), let second = constantInteger(right) else { return nil }
            return constantResult(name, first, second)
        default:
            return nil
        }
    }

    private func constantResult(_ name: ArithmeticOperator, _ left: Int, _ right: Int) -> Int? {
        let result: (partialValue: Int, overflow: Bool)
        switch name {
        case .add:
            result = left.addingReportingOverflow(right)
        case .subtract:
            result = left.subtractingReportingOverflow(right)
        case .multiply:
            result = left.multipliedReportingOverflow(by: right)
        case .divide:
            guard right != 0 else { return nil }
            result = left.dividedReportingOverflow(by: right)
        case .remainder:
            guard right != 0 else { return nil }
            result = left.remainderReportingOverflow(dividingBy: right)
        }
        return result.overflow ? nil : result.partialValue
    }

    private func isArray(_ type: TypeRef) -> Bool {
        if case .array = type { return true }
        return false
    }

    private func stringConversionAlternative(_ type: TypeRef) -> String? {
        switch type {
        case .sequence(.arraySlice, _), .array: "use joined(separator:) or String(describing:)"
        case .structure, .enumeration, .optional: "use String(describing:)"
        default: nil
        }
    }

    private func isSwiftUIValue(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .swiftUIValue: true
        case .array(let element), .optional(let element): isSwiftUIValue(element)
        default: false
        }
    }

    func printingAlternative(_ type: TypeRef) -> String? {
        if isSwiftUIValue(type) { return nil }
        switch solver.shallow(type) {
        case .sequence(.indexSet, _): return "print Array(offsets)"
        case .sequence(.dictionary, _): return "print the keys in order with their values, as in print(dict.keys.sorted().map { \"\\($0): \\(dict[$0]!)\" })"
        case _ where isClassType(type): return "print its properties; Swift prints an object as its module and class name"
        default: return "print its fields"
        }
    }

    func checkErrorDescriptions() {
        guard !errorDescriptions.isEmpty else { return }
        let flow = ErrorFlow(resolver: self)
        for use in errorDescriptions {
            if use.isInText {
                report(.unsupportedType, at: use.position, item: "interpolating an error into Text", alternative: "interpolate error.localizedDescription, or show your own message")
                continue
            }
            let (reaching, isCaught) = flow.reachingCases(of: use.value)
            if let blocked = reaching.sorted().first(where: { !isDescribableErrorCase($0) }) {
                reportUndescribableError(anyError.cases[blocked].payload[0].type, isCaught: isCaught, at: use.position)
                continue
            }
            let unreachable = anyError.cases.indices.filter { !reaching.contains($0) && !isDescribableErrorCase($0) }
            if !unreachable.isEmpty {
                refuseUnreachableErrorText(use, cases: unreachable)
            }
        }
    }

    func isDescribableErrorCase(_ index: Int) -> Bool {
        guard let payload = anyError.cases[index].payload.first?.type, !solver.isPoisoned(payload) else { return true }
        return isDescribableComposite(payload, isExistential: true)
    }

    private func reportUndescribableError(_ type: TypeRef, isCaught: Bool, at position: Int32) {
        let name = solver.describe(type)
        guard isURLError(type) || isFoundationJSONError(type) else {
            report(.unsupportedType, at: position, item: "printing an error that can be \(name), which the engine cannot describe", alternative: printingAlternative(type))
            return
        }
        let article = name.first.map { "AEIOU".contains($0) } == true ? "an" : "a"
        guard isCaught else {
            report(
                .unsupportedType,
                at: position,
                item: "printing an error held outside the catch that caught it, in a program that can throw \(article) \(name), whose text Foundation fills with details the engine cannot match",
                alternative: "print error itself inside its catch, where the engine can tell which errors arrive, or print error.localizedDescription"
            )
            return
        }
        report(
            .unsupportedType,
            at: position,
            item: "printing an error that can be \(article) \(name), whose text Foundation fills with details the engine cannot match",
            alternative: "print error.localizedDescription, or handle \(name) in a catch of its own first, as in catch let error as \(name) { print(error.localizedDescription) }"
        )
    }

    private func refuseUnreachableErrorText(_ use: ErrorDescriptionUse, cases: [Int]) {
        let at = use.position
        let value = use.value
        let inner = Expr(value.kind, type: value.type, position: value.position)
        let held = Variable(name: "", isMutable: false, type: value.type, owner: use.owner)
        let result = Variable(name: "", isMutable: true, type: value.type, owner: use.owner)
        let heldRead = Expr(.variable(held), type: held.type, position: at)
        let refusal = Stmt.expression(library(.refuseErrorText, [], .void, at: at))
        let refused = cases.map { index in
            SwitchCase(patterns: [.enumCase(index, [.wildcard])], guardCondition: nil, body: [refusal])
        }
        value.kind = .viewStatements([
            .declare(held, inner),
            .switchOver(heldRead, refused + [SwitchCase(patterns: [.wildcard], guardCondition: nil, body: [])], target: JumpTarget()),
            .assign(target: Expr(.variable(result), type: result.type, position: at), value: heldRead, position: at),
        ], result: result)
    }

    private func isDescribable(_ type: TypeRef) -> Bool {
        if let identity = nominalIdentity(solver.shallow(type)), archetypes.contains(identity) { return true }
        return switch solver.shallow(type) {
        case .int, .double, .bool, .string, .uuid, .substring, .character, .date: true
        case .array(let element), .sequence(.arraySlice, let element), .sequence(.set, let element), .sequence(.dictionaryKeys, let element),
             .sequence(.dictionaryValues, let element):
            isDescribable(element) && !isComposite(element)
        case .optional(let wrapped): isDescribable(wrapped) && !isComposite(wrapped)
        case .structure, .enumeration: isDescribableComposite(type, isExistential: false)
        default: false
        }
    }

    private func isComposite(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .structure, .enumeration: true
        case .array(let element), .optional(let element), .sequence(_, let element): isComposite(element)
        default: false
        }
    }

    func isDescribableComposite(_ type: TypeRef, isExistential: Bool) -> Bool {
        switch solver.shallow(type) {
        case .enumeration(let declaration) where declaration.isExistentialError:
            return !isExistential && declaration.cases.allSatisfy { $0.payload.allSatisfy { isDescribableComposite($0.type, isExistential: true) } }
        case .enumeration(let declaration):
            guard isDescribedByItsFields(type) else { return false }
            return declaration.cases.allSatisfy { $0.payload.allSatisfy { isDescribedInsideAComposite($0.type) } }
        case .structure(let declaration):
            guard isDescribedByItsFields(type) else { return false }
            return declaration.fields.allSatisfy { !$0.isStateBox && isDescribedInsideAComposite($0.type) }
        default:
            return false
        }
    }

    private func isDescribedByItsFields(_ type: TypeRef) -> Bool {
        guard let identity = nominalIdentity(solver.shallow(type)) else { return false }
        if case .structure(let structure) = solver.shallow(type), structure === cancellationErrorDeclaration { return true }
        if isCapabilityFailure(type) { return true }
        if isClassType(type) { return false }
        return nominalDeclarations[identity] != nil && viewStructs[identity] == nil && outerTypes[identity] == nil
    }

    private func isDescribedInsideAComposite(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .int, .double, .bool, .string, .character, .substring: true
        case .array(let element): isDescribedInsideAComposite(element)
        case .optional(let wrapped): isDescribedInsideAComposite(wrapped)
        default: false
        }
    }
}
