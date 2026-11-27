import EngineBytecode

extension Machine {
    func performTransactionOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .requestAnimation:
            guard let object = registers.refs[0] else { return .invalidViewArgument }
            return beginAnimationScope(animation: object)
        case .requestPlainTransaction:
            beginAnimationScope(.animation(nil))
        case .endAnimation:
            endAnimationScope()
        default:
            return nil
        }
        return nil
    }
}
