import EngineBytecode

public enum ProgramChrome: Sendable, Equatable {
    case native
    case contained

    public static var platformDefault: ProgramChrome {
        #if os(iOS)
        .native
        #else
        .contained
        #endif
    }
}

struct NavigationState {
    var drawsNatively = false
    var dismissRequests: [Int] = []
}

let maximumNativeDismissRequests = 256

extension Machine {
    public var drawsNavigationNatively: Bool {
        get { navigation.drawsNatively }
        set { navigation.drawsNatively = newValue }
    }

    public func takeNativeDismissRequests() -> [Int] {
        defer { navigation.dismissRequests = [] }
        return navigation.dismissRequests
    }

    func performNavigationOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        guard operation == .nativeNavigation else { return nil }
        let serial = registers.raw[0]
        if serial == nativeNavigationQuery {
            registers.resultRaw[0] = navigation.drawsNatively ? 1 : 0
        } else if navigation.dismissRequests.count < maximumNativeDismissRequests, !navigation.dismissRequests.contains(serial) {
            navigation.dismissRequests.append(serial)
        }
        return nil
    }
}
