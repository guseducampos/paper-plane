import EngineBytecode

extension Machine {
    public func takeTransaction() -> BatchTransaction {
        defer { requestedTransaction = nil }
        return requestedTransaction ?? .plain
    }

    func performTransactionOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .requestAnimation:
            guard requestedTransaction == nil else { return nil }
            guard let animation = valueNode(registers.refs[0]) else { return viewTreeProblem ?? .invalidViewArgument }
            requestedTransaction = .animation(animation)
        case .requestPlainTransaction:
            guard requestedTransaction == nil else { return nil }
            requestedTransaction = .animation(nil)
        default:
            return nil
        }
        return nil
    }
}
