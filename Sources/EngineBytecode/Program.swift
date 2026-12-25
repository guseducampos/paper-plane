public struct FunctionCode: Sendable {
    public var name: String
    public var code: [Instruction]
    public var positions: [Int32]
    public var rawSlots: Int
    public var refSlots: Int
    public var captureRawStart: Int
    public var captureRefStart: Int
    public var selfClosureSlot: Int?

    public init(
        name: String,
        code: [Instruction],
        positions: [Int32],
        rawSlots: Int,
        refSlots: Int,
        captureRawStart: Int,
        captureRefStart: Int,
        selfClosureSlot: Int?
    ) {
        self.name = name
        self.code = code
        self.positions = positions
        self.rawSlots = rawSlots
        self.refSlots = refSlots
        self.captureRawStart = captureRawStart
        self.captureRefStart = captureRefStart
        self.selfClosureSlot = selfClosureSlot
    }
}

public struct CaptureLayout: Sendable {
    public var rawSources: [UInt16]
    public var refSources: [UInt16]

    public init(rawSources: [UInt16], refSources: [UInt16]) {
        self.rawSources = rawSources
        self.refSources = refSources
    }
}

public struct DescribedStride: Sendable, Hashable {
    public let raw: Int
    public let ref: Int

    public init(raw: Int, ref: Int) {
        self.raw = raw
        self.ref = ref
    }
}

public struct DescribedField: Sendable, Hashable {
    public let label: String?
    public let descriptor: ValueDescriptor
    public let offset: DescribedStride

    public init(label: String?, descriptor: ValueDescriptor, offset: DescribedStride) {
        self.label = label
        self.descriptor = descriptor
        self.offset = offset
    }
}

public struct DescribedCase: Sendable, Hashable {
    public let name: String
    public let fields: [DescribedField]

    public init(name: String, fields: [DescribedField]) {
        self.name = name
        self.fields = fields
    }
}

public let programModuleName = "program"

public indirect enum ValueDescriptor: Sendable, Hashable {
    case int
    case double
    case bool
    case string
    case uuid
    case date
    case array(ValueDescriptor)
    case optional(ValueDescriptor)
    case structure(name: String, fields: [DescribedField], stride: DescribedStride)
    case enumeration(cases: [DescribedCase], stride: DescribedStride)
    case anyOf([ValueDescriptor], stride: DescribedStride)

    public var rawStride: Int {
        switch self {
        case .int, .double, .bool, .date: 1
        case .uuid: 2
        case .string, .array: 0
        case .optional(let wrapped): 1 + wrapped.rawStride
        case .structure(_, _, let stride), .enumeration(_, let stride), .anyOf(_, let stride): stride.raw
        }
    }

    public var refStride: Int {
        switch self {
        case .int, .double, .bool, .uuid, .date: 0
        case .string, .array: 1
        case .optional(let wrapped): wrapped.refStride
        case .structure(_, _, let stride), .enumeration(_, let stride), .anyOf(_, let stride): stride.ref
        }
    }
}

public enum ViewArgumentKind: Sendable, Hashable {
    case double
    case int
    case bool
    case string
    case view
    case views
    case action
    case boolBinding
    case stringBinding
    case intBinding
    case doubleBinding
    case date
    case dateBinding
    case optionalIntBinding
    case optionalDoubleBinding
    case optionalDateBinding
    case numbers
    case integers
}

public let conditionalViewAPI = -3
public let forEachViewAPI = -4
public let forEachElementAPI = -5
public let plottableViewAPI = -6
public let unboundedNumberViewAPI = -8
public let closedRangeViewAPI = -10
public let staticValueViewAPI = -11
public let textPartViewAPI = -12
public let changeObserverViewAPI = -15
public let intermediateActionBatches = 8
public let maximumIntermediateActions = 4096
public let maximumAnimationSnapshotWords = 1_048_576
public let axisViewAPI = -18
public let navigationContainerViewAPI = -19
public let navigationScreenViewAPI = -20
public let navigationLinkViewAPI = -22
public let navigationLinkEntryCase = 0
public let navigationLinkEntryCaseArgument = 4
public let navigationTakenCasesArgument = 7
public let maximumCostlyContainerNesting = 12
public let maximumUnavailableViewNesting = 4
public let maximumFormRows = 200
public let maximumPushedScreens = 256
public let maximumNavigationWriteBackRounds = 8
public let maximumSliderSteps = 500.0

public func isSafeSliderStep(lower: Double, upper: Double, step: Double) -> Bool {
    guard lower.isFinite, upper.isFinite, step.isFinite, step > 0 else { return false }
    let span = upper - lower
    return span >= step && span / step <= maximumSliderSteps
}
public let tabViewViewAPI = -26
public let tabItemViewAPI = -27
public let tabBadgeArgument = 5
public let pickerViewAPI = -30
public let splitViewViewAPI = -35
public let geometryReaderViewAPI = -66
public let chartDecorationViewAPI = -67
public let axisMarksViewAPI = -68
public let scrollReaderViewAPI = -69
public let chartScaleDomainViewAPI = -70
public let chartSelectionViewAPI = -71
public let pageIndexStyleViewAPI = -72
public let datePlottableViewAPI = -73
public let formattedNumberPartViewAPI = -74
public let formattedDatePartViewAPI = -75
public let dateStylePartViewAPI = -76
public let timerReceiverViewAPI = -77
public let lazyRowsViewAPI = -79
public let navigationDestinationSiteViewAPI = -80
public let spatialTapGestureViewAPI = -81
public let dragGestureViewAPI = -82
public let canvasViewAPI = -83
public let maximumCanvasNodes = 1024
public let metalShaderViewAPI = -84
public let maximumMetalShaderSourceBytes = 16_384
public let maximumMetalShaderParameters = 8
public let maximumMetalShaderLoopIterations = 128
public let maximumMetalShaderLoopNesting = 2
public let maximumMetalShaderLoopProduct = 256
public let maximumMetalShaderTotalLoopIterations = 512
public let maximumMetalShaderNodes = 16
public let maximumAxisStrideCount = 1000
public let navigationNativeArgument = 8
public let nativeNavigationQuery = -1
public let listEditingViewAPI = -36
public let listEditingDeleteArgument = 2
public let listEditingMoveArgument = 3
public let maximumLazyRows = 100_000
public let maximumLazyListRows = 10_000
public let maximumLazyRowSteps = 16_000
public let maximumLazyRowStepsPerTurn = maximumLazyRowSteps
public let maximumLazyRowSizingSteps = 200_000
public let smallestTimerInterval = 0.01
public let largestTimerInterval = 86_400.0
public let maximumTimerTicksPerSecond = 250
public let chartDateUnitNames = ["second", "minute", "hour", "day", "weekOfYear", "month", "quarter", "year"]
public let maximumGeometryReaders = 64
public let maximumAdaptiveGridTracks = 10_000
public let smallestAdaptiveGridMinimum = 1.0
public let maximumRepeatedGeometryReports = 60
public let geometryReportHistory = 16
public let costlyContainerAPIs: Set<Int> = [navigationContainerViewAPI, tabViewViewAPI, pickerViewAPI, splitViewViewAPI, geometryReaderViewAPI, metalShaderViewAPI]
public let customLabelStyleViewAPI = -52
public let pathViewAPI = -60
public let shapeTransformViewAPI = -61
public let strokeStyleViewAPI = -62
public let styledStrokeViewAPI = -63
public let customShapeViewAPI = -64
public let maximumShapeSteps = 200_000
public let maximumShapeStepsPerPass = 2_000_000
public let maximumShapeInputWords = 320_000
public let strokeStyleDashArgument = 4
public let maximumDashCount = 256
public let maximumPathNumbers = 80_000
public let maximumDrawnPathNumbers = 320_000
public let maximumEncodedNesting = 1024
public let maximumEncodedValues = 5_000
public let maximumEncodedTextBytes = 524_288
public let maximumConvertedBytes = 8_000_000
public let customButtonStyleViewAPI = -55

public struct ViewLayoutFlags: OptionSet, Sendable {
    public let rawValue: UInt8

    public init(rawValue: UInt8) {
        self.rawValue = rawValue
    }

    public static let isButton = ViewLayoutFlags(rawValue: 1 << 0)
    public static let isCostly = ViewLayoutFlags(rawValue: 1 << 1)
    public static let isUnavailable = ViewLayoutFlags(rawValue: 1 << 2)
    public static let isFormRowGroup = ViewLayoutFlags(rawValue: 1 << 3)
}

public struct ViewLayout: Sendable, Hashable {
    public let api: Int
    public let arguments: [ViewArgumentKind?]
    public let position: Int32
    private let storedRawCount: UInt16
    private let storedRefCount: UInt16
    private let rawFlags: UInt8

    public var rawCount: Int { Int(storedRawCount) }
    public var refCount: Int { Int(storedRefCount) }
    public var checksEveryNumber: Bool { rawFlags & 1 != 0 }
    public var checksBadgeOnly: Bool { rawFlags & 2 != 0 }
    public var hasCheckedRaw: Bool { rawFlags & 4 != 0 }

    public init(api: Int, arguments: [ViewArgumentKind?], position: Int32 = 0) {
        self.api = api
        self.arguments = arguments
        self.position = position
        let checksEvery = api >= 0 || api == plottableViewAPI || api == closedRangeViewAPI
            || api == axisViewAPI || api == shapeTransformViewAPI || api == strokeStyleViewAPI
            || api == metalShaderViewAPI || api == axisMarksViewAPI
        let checksBadge = api == tabItemViewAPI
        var raw = 0
        var refs = 0
        var hasChecked = false
        for (index, kind) in arguments.enumerated() {
            guard let kind else { continue }
            switch kind {
            case .double, .int:
                raw += 1
                if checksEvery || (checksBadge && index == tabBadgeArgument) {
                    hasChecked = true
                }
            case .date:
                raw += 1
                hasChecked = true
            case .bool:
                raw += 1
            default:
                refs += 1
            }
        }
        storedRawCount = UInt16(raw)
        storedRefCount = UInt16(refs)
        rawFlags = (checksEvery ? 1 : 0) | (checksBadge ? 2 : 0) | (hasChecked ? 4 : 0)
    }

    public static func == (lhs: ViewLayout, rhs: ViewLayout) -> Bool {
        lhs.api == rhs.api && lhs.position == rhs.position && lhs.arguments == rhs.arguments
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(api)
        hasher.combine(position)
        hasher.combine(arguments)
    }
}

public struct Program: Sendable {
    public var functions: [FunctionCode]
    public var rawConstants: [Int]
    public var strings: [String]
    public var descriptors: [ValueDescriptor]
    public var captureLayouts: [CaptureLayout]
    public var entry: Int
    public var globalRawSlots: Int
    public var globalRefSlots: Int
    public var globalVariables: Int
    public var rootView: Int?
    public var actionInvoker: Int?
    public var rootSetup: Int?
    public var taskInvoker: Int?
    public var shapeInvoker: Int?
    public var canvasInvoker: Int?
    public var lazyRowInvoker: Int?
    public var lazyRowRestoredRawSlots: [Int]
    public var lazyRowRestoredRefSlots: [Int]
    public var lazyRowCaptureComparisons: [RowCaptureComparison]
    public var closureCaptureComparisons: [Int: RowCaptureComparison]
    public var listEditOffsetsSlot: Int?
    public var viewLayouts: [ViewLayout]
    public var buttonAPIs: Set<Int>
    public var costlyViewAPIs: Set<Int>
    public var formRowGroupAPIs: Set<Int>
    public var unavailableViewAPIs: Set<Int>
    public var describedStates: [DescribedState]
    public var nominalStateShapes: [NominalStateShape]

    public init(
        functions: [FunctionCode],
        rawConstants: [Int],
        strings: [String],
        descriptors: [ValueDescriptor],
        captureLayouts: [CaptureLayout],
        entry: Int,
        globalRawSlots: Int,
        globalRefSlots: Int,
        globalVariables: Int,
        rootView: Int? = nil,
        actionInvoker: Int? = nil,
        rootSetup: Int? = nil,
        taskInvoker: Int? = nil,
        shapeInvoker: Int? = nil,
        canvasInvoker: Int? = nil,
        lazyRowInvoker: Int? = nil,
        lazyRowRestoredRawSlots: [Int] = [],
        lazyRowRestoredRefSlots: [Int] = [],
        lazyRowCaptureComparisons: [RowCaptureComparison] = [],
        closureCaptureComparisons: [Int: RowCaptureComparison] = [:],
        listEditOffsetsSlot: Int? = nil,
        viewLayouts: [ViewLayout] = [],
        buttonAPIs: Set<Int> = [],
        costlyViewAPIs: Set<Int> = [],
        formRowGroupAPIs: Set<Int> = [],
        unavailableViewAPIs: Set<Int> = [],
        describedStates: [DescribedState] = [],
        nominalStateShapes: [NominalStateShape] = []
    ) {
        self.functions = functions
        self.rawConstants = rawConstants
        self.strings = strings
        self.descriptors = descriptors
        self.captureLayouts = captureLayouts
        self.entry = entry
        self.globalRawSlots = globalRawSlots
        self.globalRefSlots = globalRefSlots
        self.globalVariables = globalVariables
        self.rootView = rootView
        self.actionInvoker = actionInvoker
        self.rootSetup = rootSetup
        self.taskInvoker = taskInvoker
        self.shapeInvoker = shapeInvoker
        self.canvasInvoker = canvasInvoker
        self.lazyRowInvoker = lazyRowInvoker
        self.lazyRowRestoredRawSlots = lazyRowRestoredRawSlots
        self.lazyRowRestoredRefSlots = lazyRowRestoredRefSlots
        self.lazyRowCaptureComparisons = lazyRowCaptureComparisons
        self.closureCaptureComparisons = closureCaptureComparisons
        self.listEditOffsetsSlot = listEditOffsetsSlot
        self.viewLayouts = viewLayouts
        self.buttonAPIs = buttonAPIs
        self.costlyViewAPIs = costlyContainerAPIs.union(costlyViewAPIs)
        self.formRowGroupAPIs = formRowGroupAPIs.union([conditionalViewAPI, forEachViewAPI, forEachElementAPI])
        self.unavailableViewAPIs = unavailableViewAPIs
        self.describedStates = describedStates
        self.nominalStateShapes = nominalStateShapes
    }
}

public enum PathSegmentLayout {
    public static func operandCount(_ command: Int) -> Int? {
        switch command {
        case 0, 1: 2
        case 2: 4
        case 3: 6
        case 4: 8
        case 5, 7, 9, 12: 4
        case 6, 11: 6
        case 8: 0
        case 10: 5
        default: nil
        }
    }

    public static func isFlag(_ command: Int, operand: Int) -> Bool {
        command == 4 && (operand == 3 || operand == 5 || operand == 7)
    }
}
