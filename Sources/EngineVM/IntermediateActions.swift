import EngineBytecode

private let maximumExpiredCallbackIDs = 65_536

struct KeptAction {
    let action: RecordedAction
    let batch: Int
    let isChangeCallback: Bool
}

struct IntermediateActions {
    var kept: [KeptAction] = []
    var batch = 0
    var changeCallbackIDs: Set<Int> = []
    var expiredCallbackIDs: Set<Int> = []
}

extension Machine {
    public func startIntermediateActionBatch() {
        intermediate.batch += 1
        let oldest = intermediate.batch - intermediateActionBatches
        releaseKeptActions { $0.batch <= oldest }
    }

    public func isExpiredChangeCallback(_ index: Int) -> Bool {
        intermediate.expiredCallbackIDs.contains(index)
    }

    func noteChangeCallbackID(_ identity: Int) {
        intermediate.changeCallbackIDs.insert(identity)
    }

    func keepIntermediateActions(_ actions: [RecordedAction]) {
        for action in actions {
            intermediate.kept.append(KeptAction(action: action, batch: intermediate.batch, isChangeCallback: intermediate.changeCallbackIDs.contains(action.identity)))
        }
        intermediate.changeCallbackIDs = []
    }

    func capIntermediateActions() {
        let current = intermediate.batch
        while intermediate.kept.count > maximumIntermediateActions, let first = intermediate.kept.first, first.batch < current {
            releaseKeptActions { $0.batch == first.batch }
        }
    }

    var hasIntermediateActionsOfThisBatch: Bool {
        intermediate.kept.last?.batch == intermediate.batch
    }

    func takeLifecycleActionsOfThisBatch(keepingOnly identities: Set<Int>) -> [RecordedAction] {
        let batch = intermediate.batch
        releaseKeptActions(markingExpired: false) { $0.batch == batch && !$0.isChangeCallback && identities.contains($0.action.identity) }
        let lifecycle = intermediate.kept.filter { $0.batch == batch && !$0.isChangeCallback }.map(\.action)
        intermediate.kept.removeAll { $0.batch == batch && !$0.isChangeCallback }
        return lifecycle
    }

    func intermediateAction(_ index: Int) -> RecordedAction? {
        intermediate.kept.last(where: { $0.action.identity == index })?.action
    }

    func releaseAllIntermediateActions() {
        releaseKeptActions(markingExpired: false) { _ in true }
        intermediate.expiredCallbackIDs = []
    }

    private func releaseKeptActions(markingExpired: Bool = true, where shouldRelease: (KeptAction) -> Bool) {
        var remaining: [KeptAction] = []
        for entry in intermediate.kept {
            guard shouldRelease(entry) else {
                remaining.append(entry)
                continue
            }
            heap.release(entry.action.closure)
            if markingExpired, entry.isChangeCallback {
                intermediate.expiredCallbackIDs.insert(entry.action.identity)
            }
        }
        intermediate.kept = remaining
        if intermediate.expiredCallbackIDs.count > maximumExpiredCallbackIDs {
            let newest = intermediate.expiredCallbackIDs.sorted().suffix(maximumExpiredCallbackIDs / 2)
            intermediate.expiredCallbackIDs = Set(newest)
        }
    }
}
