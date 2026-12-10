import EngineBytecode

public enum ViewArgument: Sendable, Equatable {
    case double(Double)
    case int(Int)
    case bool(Bool)
    case string(String)
    case view(ViewNode)
    case views([ViewNode])
    case action(Int)
    case boolBinding(Int, Bool)
    case stringBinding(Int, String)
    case intBinding(Int, Int)
    case doubleBinding(Int, Double)
    case optionalIntBinding(Int, Int?)
    case optionalDoubleBinding(Int, Double?)
    case numbers([Double])
    case integers([Int])
    case texts([String])

    public static func == (lhs: ViewArgument, rhs: ViewArgument) -> Bool {
        switch lhs {
        case .double(let left):
            guard case .double(let right) = rhs else { return false }
            return left.bitPattern == right.bitPattern
        case .int(let left):
            guard case .int(let right) = rhs else { return false }
            return left == right
        case .bool(let left):
            guard case .bool(let right) = rhs else { return false }
            return left == right
        case .string(let left):
            guard case .string(let right) = rhs else { return false }
            return left.utf8.elementsEqual(right.utf8)
        case .view(let left):
            guard case .view(let right) = rhs else { return false }
            return left == right
        case .views(let left):
            guard case .views(let right) = rhs else { return false }
            return left == right
        case .action(let left):
            guard case .action(let right) = rhs else { return false }
            return left == right
        case .boolBinding(let leftID, let left):
            guard case .boolBinding(let rightID, let right) = rhs else { return false }
            return leftID == rightID && left == right
        case .stringBinding(let leftID, let left):
            guard case .stringBinding(let rightID, let right) = rhs else { return false }
            return leftID == rightID && left.utf8.elementsEqual(right.utf8)
        case .intBinding(let leftID, let left):
            guard case .intBinding(let rightID, let right) = rhs else { return false }
            return leftID == rightID && left == right
        case .doubleBinding(let leftID, let left):
            guard case .doubleBinding(let rightID, let right) = rhs else { return false }
            return leftID == rightID && left.bitPattern == right.bitPattern
        case .optionalIntBinding(let leftID, let left):
            guard case .optionalIntBinding(let rightID, let right) = rhs else { return false }
            return leftID == rightID && left == right
        case .optionalDoubleBinding(let leftID, let left):
            guard case .optionalDoubleBinding(let rightID, let right) = rhs else { return false }
            return leftID == rightID && left?.bitPattern == right?.bitPattern
        case .numbers(let left):
            guard case .numbers(let right) = rhs else { return false }
            return left.count == right.count && (sharesStorage(left, right) || zip(left, right).allSatisfy { $0.bitPattern == $1.bitPattern })
        case .integers(let left):
            guard case .integers(let right) = rhs else { return false }
            return left == right
        case .texts(let left):
            guard case .texts(let right) = rhs else { return false }
            return left.count == right.count && (sharesStorage(left, right) || zip(left, right).allSatisfy { $0.utf8.elementsEqual($1.utf8) })
        }
    }

    private static func sharesStorage<Element>(_ left: [Element], _ right: [Element]) -> Bool {
        left.withUnsafeBufferPointer { mine in right.withUnsafeBufferPointer { theirs in mine.baseAddress == theirs.baseAddress } }
    }

}

public struct ViewNode: Sendable, Equatable {
    public let api: Int
    public let arguments: [ViewArgument?]

    public init(api: Int, arguments: [ViewArgument?]) {
        self.api = api
        self.arguments = arguments
    }

    private func argument(_ index: Int) -> ViewArgument? {
        index < arguments.count ? arguments[index] : nil
    }

    public var staticValue: Int? {
        api == staticValueViewAPI ? int(0) : nil
    }

    public func argumentValue(_ index: Int) -> ViewArgument? {
        argument(index)
    }

    public func string(_ index: Int) -> String? {
        if case .string(let value)? = argument(index) { return value }
        return nil
    }

    public func double(_ index: Int) -> Double? {
        switch argument(index) {
        case .double(let value)?: return value
        case .view(let node)? where node.api == unboundedNumberViewAPI: return .infinity
        default: return nil
        }
    }

    public func int(_ index: Int) -> Int? {
        if case .int(let value)? = argument(index) { return value }
        return nil
    }

    public func bool(_ index: Int) -> Bool? {
        if case .bool(let value)? = argument(index) { return value }
        return nil
    }

    public func action(_ index: Int) -> Int {
        if case .action(let value)? = argument(index) { return value }
        return -1
    }

    public func boolBinding(_ index: Int) -> (id: Int, value: Bool)? {
        if case .boolBinding(let id, let value)? = argument(index) { return (id, value) }
        return nil
    }

    public func stringBinding(_ index: Int) -> (id: Int, value: String)? {
        if case .stringBinding(let id, let value)? = argument(index) { return (id, value) }
        return nil
    }

    public func intBinding(_ index: Int) -> (id: Int, value: Int)? {
        if case .intBinding(let id, let value)? = argument(index) { return (id, value) }
        return nil
    }

    public func optionalIntBinding(_ index: Int) -> (id: Int, value: Int?)? {
        if case .optionalIntBinding(let id, let value)? = argument(index) { return (id, value) }
        return nil
    }

    public func optionalDoubleBinding(_ index: Int) -> (id: Int, value: Double?)? {
        if case .optionalDoubleBinding(let id, let value)? = argument(index) { return (id, value) }
        return nil
    }

    public func doubleBinding(_ index: Int) -> (id: Int, value: Double)? {
        if case .doubleBinding(let id, let value)? = argument(index) { return (id, value) }
        return nil
    }

    public func intRange(_ index: Int) -> ClosedRange<Int>? {
        guard case .view(let node)? = argument(index), node.api == closedRangeViewAPI,
              case .int(let lower)? = node.argument(0), case .int(let upper)? = node.argument(1), lower <= upper else {
            return nil
        }
        return lower...upper
    }

    public func doubleRange(_ index: Int) -> ClosedRange<Double>? {
        guard case .view(let node)? = argument(index), node.api == closedRangeViewAPI,
              case .double(let lower)? = node.argument(0), case .double(let upper)? = node.argument(1), lower <= upper else {
            return nil
        }
        return lower...upper
    }

    public func view(_ index: Int) -> ViewNode {
        if case .view(let value)? = argument(index) { return value }
        return ViewNode(api: -1, arguments: [])
    }

    public func numbers(_ index: Int) -> [Double] {
        if case .numbers(let value)? = argument(index) { return value }
        return []
    }

    public func views(_ index: Int) -> [ViewNode] {
        if case .views(let value)? = argument(index) { return value }
        return []
    }

    public func integers(_ index: Int) -> [Int]? {
        if case .integers(let value)? = argument(index) { return value }
        return nil
    }

    public func texts(_ index: Int) -> [String]? {
        if case .texts(let value)? = argument(index) { return value }
        return nil
    }
}

public enum BindingWrite: Sendable, Equatable {
    case written
    case unchanged
    case ignored
    case exceededMemory
    case trapped(MachineTrap)
}

public struct GesturePayload: Sendable, Equatable {
    public var locationX: Double
    public var locationY: Double
    public var startLocationX: Double
    public var startLocationY: Double
    public var translationWidth: Double
    public var translationHeight: Double
    public var predictedEndLocationX: Double
    public var predictedEndLocationY: Double
    public var predictedEndTranslationWidth: Double
    public var predictedEndTranslationHeight: Double

    public init(
        locationX: Double = 0,
        locationY: Double = 0,
        startLocationX: Double = 0,
        startLocationY: Double = 0,
        translationWidth: Double = 0,
        translationHeight: Double = 0,
        predictedEndLocationX: Double = 0,
        predictedEndLocationY: Double = 0,
        predictedEndTranslationWidth: Double = 0,
        predictedEndTranslationHeight: Double = 0
    ) {
        self.locationX = GesturePayload.sanitize(locationX)
        self.locationY = GesturePayload.sanitize(locationY)
        self.startLocationX = GesturePayload.sanitize(startLocationX)
        self.startLocationY = GesturePayload.sanitize(startLocationY)
        self.translationWidth = GesturePayload.sanitize(translationWidth)
        self.translationHeight = GesturePayload.sanitize(translationHeight)
        self.predictedEndLocationX = GesturePayload.sanitize(predictedEndLocationX)
        self.predictedEndLocationY = GesturePayload.sanitize(predictedEndLocationY)
        self.predictedEndTranslationWidth = GesturePayload.sanitize(predictedEndTranslationWidth)
        self.predictedEndTranslationHeight = GesturePayload.sanitize(predictedEndTranslationHeight)
    }

    private static func sanitize(_ value: Double) -> Double {
        guard value.isFinite else { return 0 }
        return min(max(value, -1e9), 1e9)
    }

    public func field(_ index: Int) -> Double {
        switch index {
        case 0: locationX
        case 1: locationY
        case 2: startLocationX
        case 3: startLocationY
        case 4: translationWidth
        case 5: translationHeight
        case 6: predictedEndLocationX
        case 7: predictedEndLocationY
        case 8: predictedEndTranslationWidth
        case 9: predictedEndTranslationHeight
        default: 0
        }
    }
}

public enum ProgramEvent: Sendable, Equatable {
    case action(Int)
    case gestureAction(action: Int, payload: GesturePayload)
    case unattendedAction(Int)
    case systemAction(Int)
    case write(Int, ViewArgument)
    case bindingCommit(Int)
    case actionGroup([Int])
    case listEdit(ListEdit)
    case startTask(action: Int, token: Int)
    case resumeTask(Int)
    case cancelTask(token: Int)
    case timerTick(key: Int)
    case renderLazyRows

    public var isHostWrite: Bool {
        if case .write = self { return true }
        return false
    }

    public var isPartOfABindingWrite: Bool {
        switch self {
        case .write, .bindingCommit: true
        default: false
        }
    }

    public var keepsRemovedActions: Bool {
        switch self {
        case .systemAction, .write, .bindingCommit: true
        default: isUnattended
        }
    }

    public var isUnattended: Bool {
        switch self {
        case .unattendedAction, .startTask, .resumeTask, .cancelTask, .timerTick, .renderLazyRows: true
        default: false
        }
    }
}

public struct ListEditRow: Sendable, Equatable {
    public let key: LazyRowKey
    public let offset: Int

    public init(key: LazyRowKey, offset: Int) {
        self.key = key
        self.offset = offset
    }
}

public enum ListEditDestination: Sendable, Equatable {
    case row(ListEditRow)
    case end
}

public struct ListEdit: Sendable, Equatable {
    public let commit: Int
    public let rows: [ListEditRow]
    public let destination: ListEditDestination?

    public init(commit: Int, rows: [ListEditRow], destination: ListEditDestination? = nil) {
        self.commit = commit
        self.rows = rows
        self.destination = destination
    }
}

private let editedLazyLowerArgument = 0
private let editedLazyCountArgument = 1
private let editedLazyKeysArgument = 4

extension ViewNode {
    public var editedRowCount: Int {
        guard api == lazyRowsViewAPI else { return views(0).count }
        if let texts = texts(editedLazyKeysArgument) { return texts.count }
        if let numbers = integers(editedLazyKeysArgument) { return numbers.count }
        return max(int(editedLazyCountArgument) ?? 0, 0)
    }

    public func editedRowKey(at offset: Int) -> LazyRowKey {
        guard api == lazyRowsViewAPI else {
            let row = views(0)[offset]
            if let text = row.string(0) { return .text(text) }
            return .number(row.int(0) ?? Int.min)
        }
        if let texts = texts(editedLazyKeysArgument) { return .text(texts[offset]) }
        if let numbers = integers(editedLazyKeysArgument) { return .number(numbers[offset]) }
        return .number((int(editedLazyLowerArgument) ?? 0) &+ offset)
    }

    public func editedRow(at offset: Int) -> ListEditRow {
        ListEditRow(key: editedRowKey(at: offset), offset: offset)
    }
}

public struct PublishStep: Sendable {
    public let node: ViewNode
    public let transaction: BatchTransaction

    public init(node: ViewNode, transaction: BatchTransaction) {
        self.node = node
        self.transaction = transaction
    }
}

public struct Publication: Sendable {
    public let steps: [PublishStep]
    public let transaction: BatchTransaction

    public init(steps: [PublishStep], transaction: BatchTransaction) {
        self.steps = steps
        self.transaction = transaction
    }

    public static let plain = Publication(steps: [], transaction: .plain)
}

public enum BatchTransaction: Sendable, Equatable {
    case plain
    case animation(ViewNode?)
}

public enum BatchRun: Sendable, Equatable {
    case unchanged
    case changed(groups: [BatchTransaction])
    case busy
    case stopped
}

public struct RenderedUpdate: Sendable {
    public let publication: Publication
    public let node: ViewNode

    public init(publication: Publication, node: ViewNode) {
        self.publication = publication
        self.node = node
    }

    public var transactions: [BatchTransaction] {
        publication.steps.map(\.transaction) + [publication.transaction]
    }

    public var trees: [ViewNode] {
        publication.steps.map(\.node) + [node]
    }
}

public enum UpdateRender: Sendable {
    case rendered(RenderedUpdate)
    case paused
    case busy
    case nothingPending
    case stopped
}

public struct ProgramUpdates {
    public let run: @MainActor ([ProgramEvent]) async -> BatchRun
    public let renderInPlace: @MainActor () -> UpdateRender
    public let render: @MainActor () async -> UpdateRender
    public let chrome: ProgramChrome
    public let takeNativeDismissRequests: @MainActor () -> [Int]

    public init(
        run: @escaping @MainActor ([ProgramEvent]) async -> BatchRun,
        renderInPlace: @escaping @MainActor () -> UpdateRender,
        render: @escaping @MainActor () async -> UpdateRender,
        chrome: ProgramChrome = .contained,
        takeNativeDismissRequests: @escaping @MainActor () -> [Int] = { [] }
    ) {
        self.run = run
        self.renderInPlace = renderInPlace
        self.render = render
        self.chrome = chrome
        self.takeNativeDismissRequests = takeNativeDismissRequests
    }
}

public struct ProgramFailure: Sendable, Equatable {
    public let reason: TrapReason
    public let file: String?
    public let line: Int
    public let column: Int
    public let message: String

    public init(reason: TrapReason, file: String? = nil, line: Int, column: Int, message: String) {
        self.reason = reason
        self.file = file
        self.line = line
        self.column = column
        self.message = message
    }

    public var diagnosticText: String {
        if let file, line > 0 {
            return "\(file), line \(line), column \(column): \(message)"
        }
        return line > 0 ? "line \(line), column \(column): \(message)" : message
    }
}
