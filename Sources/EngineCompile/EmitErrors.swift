import EngineBytecode
import EngineIR

extension FunctionEmitter {
    func emitErrorExit() {
        if userCodeAccessDepth > 0 {
            module.report(
                .unsupportedSyntax,
                at: currentPosition,
                item: "a throwing call inside an optional chain that changes a value",
                alternative: "call the throwing function first and store its result in a let"
            )
        }
        switch errorExits.last {
        case .jump(let target)?:
            emitExit(target: target, isBreak: true)
        case .trap(let reason)?:
            emitOp(.trap, Int(reason.rawValue))
        case nil where function.isThrowing:
            append(Instruction(.ret, a: UInt16(truncatingIfNeeded: keepRefsOnReturn)))
        case nil:
            let reason: TrapReason = function === module.resolved.main ? .errorAtTopLevel : .errorNotHandled
            emitOp(.trap, Int(reason.rawValue))
        }
    }

    func emitSuspension(nanoseconds: Int, into target: Int) {
        if userCodeAccessDepth > 0 {
            module.report(
                .unsupportedSyntax,
                at: currentPosition,
                item: "await inside an optional chain that changes a value",
                alternative: "await first and store the result in a let"
            )
        }
        emitOp(.suspend, target, nanoseconds)
    }

    func emitCheckedCall(_ call: Expr, failed: Expr, into target: Slots) {
        switch call.kind {
        case .call(let function, _), .mutatingCall(let function, _, _): checkedCallee = ObjectIdentifier(function)
        default: checkedCallee = nil
        }
        checkedFailure = failed
        emit(call, into: target)
        checkedCallee = nil
        checkedFailure = nil
        let flag: Int = withTemporaries {
            let slot = allocate(.rawSlot)
            emit(failed, into: slot)
            return slot.raw
        }
        let passed = emitJump(.jumpIfFalse, flag)
        emitErrorExit()
        patch(passed)
    }

    func refuseUncheckedThrowingCall(_ function: FunctionDecl) {
        let isChecked = checkedCallee == ObjectIdentifier(function)
        checkedCallee = nil
        guard function.isThrowing, !isChecked else { return }
        module.report(.typeMismatch, at: currentPosition, item: "call to the throwing function \(function.name) without an error check, which the resolver did not prepare")
    }

    func emitOptionalTry(_ value: Expr, recover: Stmt, into target: Slots) {
        let failure = JumpTarget()
        jumpScopes.append(JumpScope(target: failure, refTop: refTop))
        errorExits.append(.jump(failure))
        emit(value, into: target)
        errorExits.removeLast()
        let scope = jumpScopes.removeLast()
        guard !scope.breaks.isEmpty else { return }
        let end = emitJump(.jump)
        scope.breaks.forEach(patch)
        emit(recover)
        emitWide(.loadInt, target.raw, 0)
        patch(end)
    }

    func emitDoCatch(_ body: [Stmt], _ dispatch: [Stmt]) {
        let handler = JumpTarget()
        jumpScopes.append(JumpScope(target: handler, refTop: refTop))
        errorExits.append(.jump(handler))
        emitBlock(body)
        errorExits.removeLast()
        let scope = jumpScopes.removeLast()
        guard !scope.breaks.isEmpty else { return }
        let end = emitJump(.jump)
        scope.breaks.forEach(patch)
        emitBlock(dispatch)
        patch(end)
    }
}
