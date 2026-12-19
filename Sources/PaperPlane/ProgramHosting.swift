@_exported import Engine
@_exported import EngineSwiftUI

extension ProgramSession {
    @MainActor
    public func makeProgramModel() -> ProgramModel? {
        guard case .rendered(let node) = outcome, taskReady == nil, taskFinished == nil else { return nil }
        let model = ProgramModel(
            node: node,
            updates: updates,
            liveTasks: { self.liveTaskCount },
            failure: { self.failure },
            loadImage: { await self.loadImage($0) },
            drawShape: { self.shapePath(action: $0, fingerprint: $1, in: $2) },
            drawCanvas: { self.canvasDrawing(action: $0, fingerprint: $1, size: $2) },
            lazyRows: lazyRowHandlers
        )
        model.packageResources = packageResources
        taskReady = { [weak model] event in model?.deliver(event) }
        taskFinished = { [weak model] token in model?.finishTask(token) }
        startPendingTasks()
        return model
    }
}
