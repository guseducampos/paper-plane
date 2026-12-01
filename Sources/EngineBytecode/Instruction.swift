public enum Opcode: UInt16, Sendable {
    case loadInt
    case loadRawConstant
    case moveRaw
    case moveRawRange

    case loadString
    case moveRef
    case takeRef
    case moveRefRange
    case takeRefRange
    case clearRef
    case clearRefRange

    case addInt
    case subInt
    case mulInt
    case divInt
    case remInt
    case negInt
    case addIntImmediate
    case eqInt
    case neInt
    case ltInt
    case leInt

    case addDouble
    case subDouble
    case mulDouble
    case divDouble
    case negDouble
    case eqDouble
    case neDouble
    case ltDouble
    case leDouble
    case minDouble
    case maxDouble
    case absDouble
    case minInt
    case maxInt
    case absInt

    case intToDouble
    case doubleToInt
    case notBool

    case jump
    case jumpIfTrue
    case jumpIfFalse
    case jumpIfGreaterEqualInt
    case jumpIfLessInt

    case call
    case callClosure
    case ret
    case trap

    case makeClosure
    case newBox
    case boxLoadRaw
    case boxStoreRaw
    case boxLoadRef
    case boxTakeRef
    case boxStoreRef
    case boxBeginAccess
    case boxEndAccess

    case globalLoadRaw
    case globalStoreRaw
    case globalLoadRef
    case globalStoreRef
    case globalTakeRef
    case globalCheckAccess
    case globalBeginAccess
    case globalEndAccess

    case newArray
    case arrayCount
    case arrayAppend
    case arrayGetRaw
    case arrayGetRef
    case arraySetRaw
    case arraySetRef
    case arrayGet
    case arrayTake
    case arraySet
    case arrayRemoveLast
    case arrayInsert
    case arrayRemoveAt
    case arrayContainsRaw
    case arrayContainsDouble
    case arrayContainsString
    case makeView
    case globalLoadNilableRef
    case globalMarkInitialized
    case globalRequireInitialized
    case viewEnter
    case viewEnterKey
    case viewExit
    case viewStateLoad
    case viewStateStore
    case extended

    case concat
    case stringEqual
    case stringLess
    case stringCount
    case stringIsEmpty
    case stringUppercased
    case stringLowercased
    case stringHasPrefix
    case stringHasSuffix
    case describe
    case emit
    case binding
    case uuid
    case library
    case suspend
    case noteWrite
    case boxLoadRawNotingWrite
    case boxTakeRefNotingWrite
    case chargedJumpIfLessInt
}

public enum UUIDOperation: UInt16, Sendable {
    case random
    case string
    case parse
}

public enum BindingOperation: UInt16, Sendable {
    case project
    case read
    case take
    case store
    case beginAccess
    case endAccess
    case makeConstant
}

@frozen
public struct Instruction: Sendable {
    public var op: Opcode
    public var a: UInt16
    public var b: UInt16
    public var c: UInt16

    @inlinable
    public init(_ op: Opcode, a: UInt16 = 0, b: UInt16 = 0, c: UInt16 = 0) {
        self.op = op
        self.a = a
        self.b = b
        self.c = c
    }

    @inlinable
    public init(_ op: Opcode, a: UInt16 = 0, wide: Int32) {
        let bits = UInt32(bitPattern: wide)
        self.init(op, a: a, b: UInt16(truncatingIfNeeded: bits), c: UInt16(truncatingIfNeeded: bits >> 16))
    }

    @inlinable
    public var wide: Int32 {
        get { Int32(bitPattern: UInt32(b) | UInt32(c) << 16) }
        set {
            let bits = UInt32(bitPattern: newValue)
            b = UInt16(truncatingIfNeeded: bits)
            c = UInt16(truncatingIfNeeded: bits >> 16)
        }
    }
}

public let maximumLiveTasks = 256

public let maximumPresentationsPerWindow = 16
public let presentationRateWindowSeconds = 4

public enum TrapReason: UInt16, Sendable, CaseIterable {
    case arithmeticOverflow
    case divisionByZero
    case indexOutOfRange
    case nilUnwrap
    case emptyCollection
    case invalidNumericConversion
    case invalidRange
    case uninitializedGlobal
    case overlappingAccess
    case stepLimitExceeded
    case callDepthExceeded
    case memoryLimitExceeded
    case invalidViewArgument
    case viewTreeTooLarge
    case nestedButton
    case negativeCount
    case negativeLength
    case emptyRandomRange
    case infiniteRandomRange
    case removeTooMany
    case zeroStride
    case containersNestedTooDeeply
    case duplicateKeys
    case invalidDate
    case errorNotHandled
    case errorAtTopLevel
    case tooManyTasks
    case suspendedOutsideATask
    case missingEnvironmentObject
    case tooManyPresentations
    case invalidURLScheme
    case invalidCurrencyCode
    case negativeFormatPrecision
    case formatPrecisionTooLarge
    case colorsBuiltDifferently
    case patternOfAnotherType
    case formTooLarge
    case invalidSliderStep
    case unavailableViewsNestedTooDeeply
    case pathTooLarge
    case invalidPathNumber
    case shapeInputTooLarge
    case shapesTooSlow
    case tooManyGeometryReaders
    case geometryDidNotSettle
    case adaptiveGridTooLarge
    case scrollWhileTheBodyRuns
    case negativeSplits
    case encodedValueTooLarge
    case encodedTextTooLarge
    case convertedTextTooLarge
    case unmatchedErrorText
    case tooManyTimerTicks
    case timerReceivedTwice
    case navigationWouldReorder
    case navigationTooDeep
    case navigationDidNotSettle
    case changeCallbackExpired
    case animationSnapshotsTooLarge
    case observableChangedDuringAnotherChange
    case presentationChangedWithinAnAction
    case tooManyLazyRows
    case navigationChromeMismatch

    public var message: String {
        switch self {
        case .arithmeticOverflow: "arithmetic overflow"
        case .divisionByZero: "division by zero"
        case .indexOutOfRange: "index out of range"
        case .nilUnwrap: "unexpectedly found nil while unwrapping an optional value"
        case .emptyCollection: "cannot remove the last element of an empty collection"
        case .invalidNumericConversion: "double value cannot be converted to Int"
        case .invalidRange: "range requires lowerBound <= upperBound"
        case .uninitializedGlobal: "global read before its initialization"
        case .overlappingAccess: "simultaneous accesses require exclusive access"
        case .stepLimitExceeded: "step limit exceeded"
        case .callDepthExceeded: "call depth limit exceeded"
        case .memoryLimitExceeded: "memory limit exceeded"
        case .invalidViewArgument: "view argument is out of range"
        case .viewTreeTooLarge: "view tree is too large"
        case .nestedButton: "Button inside a Button"
        case .negativeCount: "Negative count not allowed"
        case .negativeLength: "Can't take a negative number of elements from a collection"
        case .emptyRandomRange: "Can't get random value with an empty range"
        case .infiniteRandomRange: "There is no uniform distribution on an infinite range"
        case .removeTooMany: "Can't remove more items from a collection than it contains"
        case .zeroStride: "Stride size must not be zero"
        case .duplicateKeys: "Dictionary literal contains duplicate keys"
        case .invalidDate: "date or date components out of the range the engine passes to Foundation"
        case .errorNotHandled: "'try!' expression unexpectedly raised an error"
        case .errorAtTopLevel: "error raised at top level"
        case .tooManyTasks: "more than \(maximumLiveTasks) tasks are running or sleeping at once"
        case .suspendedOutsideATask: "the program awaited outside a task"
        case .missingEnvironmentObject: "No Observable object of the requested type found. A View.environment(_:) for it may be missing as an ancestor of this view."
        case .invalidURLScheme: "Attempting to set an invalid URL scheme"
        case .invalidCurrencyCode: "currency code other than three letters A to Z, which the engine does not pass to Foundation"
        case .formatPrecisionTooLarge: "a fractionLength or significantDigits above \(maximumFormatPrecision), for which Foundation builds a pattern as long as the number before ignoring it"
        case .negativeFormatPrecision: "Negative count not allowed: a fractionLength or significantDigits below zero, which Foundation traps on"
        case .colorsBuiltDifferently: "comparing two colors built in different ways, other than named colors such as .red, which SwiftUI may find equal"
        case .invalidSliderStep: "a Slider step that is not above zero, is larger than its range, or divides the range into more than \(Int(maximumSliderSteps)) steps, which SwiftUI crashes or stalls on"
        case .formTooLarge: "a Form holds more than \(maximumFormRows) rows, which SwiftUI lays out in time that grows with the square of the rows; show long collections in a List"
        case .patternOfAnotherType: "the engine compiled a pattern against a value of another type"
        case .tooManyPresentations: "the program presented more than \(maximumPresentationsPerWindow) sheets, alerts or dialogs within \(presentationRateWindowSeconds) seconds"
        case .unavailableViewsNestedTooDeeply: "ContentUnavailableView is nested more than \(maximumUnavailableViewNesting) deep on macOS, where nested ones take exponential time to lay out"
        case .pathTooLarge: "a Path holds more than \(maximumPathNumbers) numbers, or the paths drawn at once hold more than \(maximumDrawnPathNumbers)"
        case .invalidPathNumber: "a Path coordinate, radius or angle is not a finite number within ±1e9"
        case .shapeInputTooLarge: "the custom shapes in one view tree hold more than \(maximumShapeInputWords) values"
        case .shapesTooSlow: "the custom shapes drawn in one layout pass ran more than \(maximumShapeStepsPerPass) steps"
        case .tooManyGeometryReaders: "a screen holds more than \(maximumGeometryReaders) GeometryReaders"
        case .geometryDidNotSettle: "GeometryReader sizes kept returning to sizes they had just had, rebuilding the screen \(maximumRepeatedGeometryReports) times in a row with nothing else happening, because a reader's content changes the reader's own size"
        case .scrollWhileTheBodyRuns: "ScrollViewProxy.scrollTo was called while a view's body was being built; call it from an action, onAppear, onChange or a task"
        case .negativeSplits: "Must take zero or more splits"
        case .encodedValueTooLarge: "a value passed to JSONEncoder holds more than \(maximumEncodedValues) values, numbers, strings, arrays, dictionaries and structs together, which Foundation would encode on the main thread for longer than a frame; encode smaller parts"
        case .encodedTextTooLarge: "a value passed to JSONEncoder holds more than \(maximumEncodedTextBytes) bytes of strings, keys and pretty-printed indentation, which Foundation would encode on the main thread for longer than a frame; encode smaller parts"
        case .convertedTextTooLarge: "a String or Data of more than \(maximumConvertedBytes) bytes was converted between String and Data, which would hold the main thread for longer than a frame"
        case .navigationWouldReorder: "a navigation change SwiftUI would reorder: a value pushed onto a stack that shows a screen from navigationDestination(isPresented:), navigationDestination(item:) or a NavigationLink with a destination, which SwiftUI keeps above every value; a state-driven destination inside NavigationStack(path:); one asked to push while another screen covers its view; one asked to push inside a List, a NavigationSplitView column or a sheet, popover or alert without a NavigationStack of its own; or a view with a shown state-driven destination leaving the screen. Push values with NavigationLink(value:) and navigationDestination(for:) instead"
        case .presentationChangedWithinAnAction: "one action presented or pushed something under one transaction and closed it under another, or closed and reopened it, where a swiftc build never shows a presentation or screen that is gone by the end of the action; open or close it under one transaction, for example inside one withAnimation"
        case .observableChangedDuringAnotherChange: "an @Observable property was changed while another @Observable property was being changed through inout or a mutating call; SwiftUI updates the screen when the second property changes and reads the first, which a swiftc build stops with an access conflict; finish one change before starting the other"
        case .animationSnapshotsTooLarge: "one batch changed more than \(maximumAnimationSnapshotWords) words of state after its first animation group, which the engine keeps to draw each group; change less state per action, or make the changes in one transaction"
        case .changeCallbackExpired: "SwiftUI asked for an onChange callback of an earlier animation group's screen after the engine had released it, which happens only when more than \(intermediateActionBatches) batches ran before SwiftUI updated the screen, or more than \(maximumIntermediateActions) such callbacks were kept"
        case .navigationDidNotSettle: "writing the bindings of screens a push replaced kept replacing screens, more than \(maximumNavigationWriteBackRounds) times in a row"
        case .navigationTooDeep: "a navigation stack would hold more than \(maximumPushedScreens) pushed screens"
        case .timerReceivedTwice: "one timer's onReceive was placed twice in the view tree, so SwiftUI would subscribe twice"
        case .tooManyTimerTicks: "the program's timers fired more than \(maximumTimerTicksPerSecond) times within one second, each of which runs program code and rebuilds the screen"
        case .unmatchedErrorText: "printed an error whose text the engine cannot match, such as a URLError, a DecodingError or an EncodingError, where the engine's check found none could arrive"
        case .adaptiveGridTooLarge: "a LazyVGrid or LazyHGrid with adaptive columns or rows was given room for more than \(maximumAdaptiveGridTracks) of them"
        case .tooManyLazyRows: "a ForEach in a lazy stack or grid holds more than \(maximumLazyRows) rows, or one in a List or Form more than \(maximumLazyListRows), which SwiftUI reads ids of on the main thread"
        case .navigationChromeMismatch: "a program whose session draws navigation with the system's own stack was drawn by a view that draws the engine's own stack inside the program's bounds; draw a ProgramSession only with a ProgramView of its model, which takes the session's chrome"
        case .containersNestedTooDeeply: "navigation stacks, split views, tab views, pickers, geometry readers or presentations are nested more than \(maximumCostlyContainerNesting) deep"
        }
    }
}
