@_exported import struct EngineVM.StateSnapshot
@_exported import struct EngineVM.ViewStateSnapshot

extension ProgramSession {
    public func stateSnapshot() -> StateSnapshot {
        guard isShowingProgram else { return StateSnapshot() }
        return machine.stateSnapshot()
    }
}
