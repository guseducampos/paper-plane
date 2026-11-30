import EngineIR

struct LazyRowNavigationCapture {
    let snapshots: [Variable]
    let declarations: [Stmt]
    let builderBody: [Stmt]
}

extension Resolver {
    var navigationStateLazyRowsCapture: [Variable] {
        [navigation?.current, navigationListFlag].compactMap { $0 }
    }

    func isNavigationStateLazyRowsCapture(_ variable: Variable) -> Bool {
        navigationStateLazyRowsCapture.contains { $0 === variable }
    }

    func capturingNavigationState(_ globals: [Variable], owner: FunctionDecl, builder: FunctionDecl, row: Expr) -> LazyRowNavigationCapture {
        let at = row.position
        let read = { (variable: Variable) in Expr(.variable(variable), type: variable.type, position: at) }
        var snapshots: [Variable] = []
        var declarations: [Stmt] = []
        var enter: [Stmt] = []
        var leave: [Stmt] = []
        for global in globals {
            let snapshot = Variable(name: "$lazyNavigation", isMutable: false, type: global.type, owner: owner)
            let saved = Variable(name: "$savedNavigation", isMutable: false, type: global.type, owner: builder)
            snapshot.isCaptured = true
            snapshots.append(snapshot)
            declarations.append(.declare(snapshot, read(global)))
            enter.append(.declare(saved, read(global)))
            enter.append(.assign(target: read(global), value: read(snapshot), position: at))
            leave.append(.assign(target: read(global), value: read(saved), position: at))
        }
        let built = Variable(name: "$lazyRow", isMutable: false, type: .view, owner: builder)
        let body = enter + [.declare(built, row)] + leave + [.returnValue(read(built), position: at)]
        return LazyRowNavigationCapture(snapshots: snapshots, declarations: declarations, builderBody: body)
    }
}

extension Expr {
    func reads(_ variable: Variable) -> Bool {
        guard case .variable(let read) = kind else { return false }
        return read === variable
    }
}
