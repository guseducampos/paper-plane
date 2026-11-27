import EngineBytecode

extension Machine {
    func performTransactionOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .requestAnimation:
            guard let animation = valueNode(registers.refs[0]) else { return viewTreeProblem ?? .invalidViewArgument }
            beginAnimationScope(.animation(animation))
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
