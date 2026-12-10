import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let gestureAlternative = "use .gesture(DragGesture().onChanged { value in ... }.onEnded { value in ... }) or .gesture(SpatialTapGesture().onEnded { value in ... })"
private let spatialTapAlternative = "write .onTapGesture(count: 1, coordinateSpace: .local) { location in ... }"

extension Resolver {
    var dragGestureValueStruct: StructDecl {
        if let dragGestureValueStorage { return dragGestureValueStorage }
        let structure = StructDecl(name: "DragGesture.Value")
        structure.fields = [
            StructField(name: "location", isMutable: false, type: pointType, hasDefault: false),
            StructField(name: "startLocation", isMutable: false, type: pointType, hasDefault: false),
            StructField(name: "translation", isMutable: false, type: sizeType, hasDefault: false),
            StructField(name: "predictedEndLocation", isMutable: false, type: pointType, hasDefault: false),
            StructField(name: "predictedEndTranslation", isMutable: false, type: sizeType, hasDefault: false),
        ]
        members[ObjectIdentifier(structure)] = NominalMembers()
        dragGestureValueStorage = structure
        return structure
    }

    var dragGestureValueType: TypeRef { .structure(dragGestureValueStruct) }

    var spatialTapGestureValueStruct: StructDecl {
        if let spatialTapGestureValueStorage { return spatialTapGestureValueStorage }
        let structure = StructDecl(name: "SpatialTapGesture.Value")
        structure.fields = [
            StructField(name: "location", isMutable: false, type: pointType, hasDefault: false),
        ]
        members[ObjectIdentifier(structure)] = NominalMembers()
        spatialTapGestureValueStorage = structure
        return structure
    }

    var spatialTapGestureValueType: TypeRef { .structure(spatialTapGestureValueStruct) }

    func isSpatialTapGestureCall(_ call: FunctionCallExprSyntax) -> Bool {
        if call.arguments.contains(where: { $0.label?.text == "coordinateSpace" }) {
            return true
        }
        let closureExpr: ExprSyntax?
        if let trailing = call.trailingClosure {
            closureExpr = ExprSyntax(trailing)
        } else if let perform = call.arguments.first(where: { $0.label?.text == "perform" }) {
            closureExpr = perform.expression
        } else {
            closureExpr = nil
        }
        guard let closure = closureExpr?.as(ClosureExprSyntax.self) else { return false }
        if let clause = closure.signature?.parameterClause {
            switch clause {
            case .simpleInput(let names): return names.count == 1
            case .parameterClause(let params): return params.parameters.count == 1
            }
        }
        return shorthandParameterCount(closure) == 1
    }

    func spatialTapGestureModifier(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        if let extra = call.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "trailing closure \(extra.label.text): of onTapGesture", alternative: spatialTapAlternative)
        }
        var countSyntax: ExprSyntax?
        var performSyntax: ExprSyntax? = call.trailingClosure.map(ExprSyntax.init)
        for argument in call.arguments {
            switch argument.label?.text {
            case "count" where countSyntax == nil:
                countSyntax = argument.expression
            case "coordinateSpace":
                try requireLocalCoordinateSpace(argument.expression)
            case "perform" where performSyntax == nil:
                performSyntax = argument.expression
            default:
                throw failure(.unsupportedMember, at: position(of: argument), item: "onTapGesture argument \(argument.label?.text ?? "_")", alternative: spatialTapAlternative)
            }
        }
        guard let performSyntax else {
            throw failure(.wrongArguments, at: at, item: "onTapGesture without a perform closure", alternative: spatialTapAlternative)
        }
        let countExpr: Expr
        if let countSyntax {
            countExpr = try coerce(try expression(countSyntax, expected: .int), to: .int, syntax: countSyntax)
        } else {
            countExpr = integerConstant(1, at: at)
        }
        let actionType = TypeRef.function(parameters: [pointType], result: .void)
        markActionClosure(performSyntax)
        let action = try coerce(try escapingArgument(performSyntax, expected: actionType), to: actionType, syntax: performSyntax)
        try rejectEscapingNonEscapingParameter(action, at: position(of: performSyntax), into: "onTapGesture")
        let baseLocal = Variable(name: "", isMutable: false, type: .view, owner: currentFunction)
        let countLocal = Variable(name: "", isMutable: false, type: .int, owner: currentFunction)
        let actionLocal = Variable(name: "", isMutable: false, type: actionType, owner: currentFunction)
        let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
        let callback = gesturePointCallback(calling: actionLocal, at: at)
        let node = Expr(.view(api: spatialTapGestureViewAPI, arguments: [
            Expr(.variable(baseLocal), type: .view, position: at),
            Expr(.variable(countLocal), type: .int, position: at),
            callback,
            integerConstant(0, at: at),
        ]), type: .view, position: at)
        return Expr(.viewStatements([
            .declare(baseLocal, receiver),
            .declare(countLocal, countExpr),
            .declare(actionLocal, action),
            .assign(target: Expr(.variable(result), type: .view, position: at), value: node, position: at),
        ], result: result), type: .view, position: at)
    }

    func gestureModifier(receiver: Expr, call: FunctionCallExprSyntax, mode: Int, at: Int32) throws -> Expr {
        guard call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty,
              call.arguments.count == 1, let only = call.arguments.first, only.label == nil else {
            throw failure(.unsupportedMember, at: at, item: "arguments of gesture", alternative: gestureAlternative)
        }
        return try resolveGestureChain(receiver: receiver, syntax: only.expression, mode: mode, at: at)
    }

    private func resolveGestureChain(receiver: Expr, syntax: ExprSyntax, mode: Int, at: Int32) throws -> Expr {
        var current = syntax
        var onChangedSyntax: ExprSyntax?
        var onEndedSyntax: ExprSyntax?
        while let call = current.as(FunctionCallExprSyntax.self),
              let member = call.calledExpression.as(MemberAccessExprSyntax.self),
              let base = member.base {
            let name = member.declName.baseName.text
            let closure = try gestureCallbackArgument(call, name: name)
            switch name {
            case "onChanged":
                guard onChangedSyntax == nil else {
                    throw failure(.unsupportedMember, at: position(of: call), item: "duplicate onChanged on gesture", alternative: gestureAlternative)
                }
                onChangedSyntax = closure
            case "onEnded":
                guard onEndedSyntax == nil else {
                    throw failure(.unsupportedMember, at: position(of: call), item: "duplicate onEnded on gesture", alternative: gestureAlternative)
                }
                onEndedSyntax = closure
            default:
                throw failure(.unsupportedMember, at: position(of: call), item: "gesture modifier \(name)", alternative: gestureAlternative)
            }
            current = base
        }
        guard let rootCall = current.as(FunctionCallExprSyntax.self),
              let callee = rootCall.calledExpression.as(DeclReferenceExprSyntax.self),
              callee.argumentNames == nil, rootCall.trailingClosure == nil, rootCall.additionalTrailingClosures.isEmpty else {
            throw failure(.unsupportedMember, at: position(of: current), item: "gesture \(text(of: current))", alternative: gestureAlternative)
        }
        let gestureName = callee.baseName.text
        switch gestureName {
        case "DragGesture":
            return try dragGestureNode(
                receiver: receiver,
                initCall: rootCall,
                onChangedSyntax: onChangedSyntax,
                onEndedSyntax: onEndedSyntax,
                mode: mode,
                at: at
            )
        case "SpatialTapGesture":
            if let onChangedSyntax {
                throw failure(.unsupportedMember, at: position(of: onChangedSyntax), item: "onChanged on SpatialTapGesture", alternative: "use SpatialTapGesture().onEnded { value in ... }")
            }
            return try spatialTapGestureChainNode(
                receiver: receiver,
                initCall: rootCall,
                onEndedSyntax: onEndedSyntax,
                mode: mode,
                at: at
            )
        default:
            throw failure(.unsupportedMember, at: position(of: rootCall), item: "gesture \(gestureName)", alternative: gestureAlternative)
        }
    }

    private func dragGestureNode(
        receiver: Expr,
        initCall: FunctionCallExprSyntax,
        onChangedSyntax: ExprSyntax?,
        onEndedSyntax: ExprSyntax?,
        mode: Int,
        at: Int32
    ) throws -> Expr {
        var minDistanceSyntax: ExprSyntax?
        for argument in initCall.arguments {
            switch argument.label?.text {
            case "minimumDistance" where minDistanceSyntax == nil:
                minDistanceSyntax = argument.expression
            case "coordinateSpace":
                try requireLocalCoordinateSpace(argument.expression)
            default:
                throw failure(.unsupportedMember, at: position(of: argument), item: "DragGesture argument \(argument.label?.text ?? "_")", alternative: "write DragGesture(minimumDistance: 10, coordinateSpace: .local)")
            }
        }
        let minDistanceExpr: Expr
        if let minDistanceSyntax {
            minDistanceExpr = try coerce(try expression(minDistanceSyntax, expected: .double), to: .double, syntax: minDistanceSyntax)
        } else {
            minDistanceExpr = Expr(.floatLiteral(10), type: .double, position: at)
        }
        let actionType = TypeRef.function(parameters: [dragGestureValueType], result: .void)
        var statements: [Stmt] = []
        let baseLocal = Variable(name: "", isMutable: false, type: .view, owner: currentFunction)
        let minDistanceLocal = Variable(name: "", isMutable: false, type: .double, owner: currentFunction)
        statements.append(.declare(baseLocal, receiver))
        statements.append(.declare(minDistanceLocal, minDistanceExpr))
        var changedCallback: Expr?
        if let onChangedSyntax {
            markActionClosure(onChangedSyntax)
            let action = try coerce(try escapingArgument(onChangedSyntax, expected: actionType), to: actionType, syntax: onChangedSyntax)
            try rejectEscapingNonEscapingParameter(action, at: position(of: onChangedSyntax), into: "DragGesture.onChanged")
            let local = Variable(name: "", isMutable: false, type: actionType, owner: currentFunction)
            statements.append(.declare(local, action))
            changedCallback = dragValueCallback(calling: local, at: at)
        }
        var endedCallback: Expr?
        if let onEndedSyntax {
            markActionClosure(onEndedSyntax)
            let action = try coerce(try escapingArgument(onEndedSyntax, expected: actionType), to: actionType, syntax: onEndedSyntax)
            try rejectEscapingNonEscapingParameter(action, at: position(of: onEndedSyntax), into: "DragGesture.onEnded")
            let local = Variable(name: "", isMutable: false, type: actionType, owner: currentFunction)
            statements.append(.declare(local, action))
            endedCallback = dragValueCallback(calling: local, at: at)
        }
        let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
        let node = Expr(.view(api: dragGestureViewAPI, arguments: [
            Expr(.variable(baseLocal), type: .view, position: at),
            integerConstant(mode, at: at),
            Expr(.variable(minDistanceLocal), type: .double, position: at),
            changedCallback,
            endedCallback,
        ]), type: .view, position: at)
        statements.append(.assign(target: Expr(.variable(result), type: .view, position: at), value: node, position: at))
        return Expr(.viewStatements(statements, result: result), type: .view, position: at)
    }

    private func spatialTapGestureChainNode(
        receiver: Expr,
        initCall: FunctionCallExprSyntax,
        onEndedSyntax: ExprSyntax?,
        mode: Int,
        at: Int32
    ) throws -> Expr {
        var countSyntax: ExprSyntax?
        for argument in initCall.arguments {
            switch argument.label?.text {
            case "count" where countSyntax == nil:
                countSyntax = argument.expression
            case "coordinateSpace":
                try requireLocalCoordinateSpace(argument.expression)
            default:
                throw failure(.unsupportedMember, at: position(of: argument), item: "SpatialTapGesture argument \(argument.label?.text ?? "_")", alternative: "write SpatialTapGesture(count: 1, coordinateSpace: .local)")
            }
        }
        let countExpr: Expr
        if let countSyntax {
            countExpr = try coerce(try expression(countSyntax, expected: .int), to: .int, syntax: countSyntax)
        } else {
            countExpr = integerConstant(1, at: at)
        }
        let actionType = TypeRef.function(parameters: [spatialTapGestureValueType], result: .void)
        var statements: [Stmt] = []
        let baseLocal = Variable(name: "", isMutable: false, type: .view, owner: currentFunction)
        let countLocal = Variable(name: "", isMutable: false, type: .int, owner: currentFunction)
        statements.append(.declare(baseLocal, receiver))
        statements.append(.declare(countLocal, countExpr))
        var callback: Expr?
        if let onEndedSyntax {
            markActionClosure(onEndedSyntax)
            let action = try coerce(try escapingArgument(onEndedSyntax, expected: actionType), to: actionType, syntax: onEndedSyntax)
            try rejectEscapingNonEscapingParameter(action, at: position(of: onEndedSyntax), into: "SpatialTapGesture.onEnded")
            let local = Variable(name: "", isMutable: false, type: actionType, owner: currentFunction)
            statements.append(.declare(local, action))
            callback = spatialTapValueCallback(calling: local, at: at)
        }
        let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
        let node = Expr(.view(api: spatialTapGestureViewAPI, arguments: [
            Expr(.variable(baseLocal), type: .view, position: at),
            Expr(.variable(countLocal), type: .int, position: at),
            callback,
            integerConstant(mode == 0 ? 1 : 2, at: at),
        ]), type: .view, position: at)
        statements.append(.assign(target: Expr(.variable(result), type: .view, position: at), value: node, position: at))
        return Expr(.viewStatements(statements, result: result), type: .view, position: at)
    }

    private func gestureCallbackArgument(_ call: FunctionCallExprSyntax, name: String) throws -> ExprSyntax {
        if let extra = call.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "trailing closure \(extra.label.text): of \(name)", alternative: gestureAlternative)
        }
        if let trailing = call.trailingClosure, call.arguments.isEmpty {
            return ExprSyntax(trailing)
        }
        if call.trailingClosure == nil, call.arguments.count == 1, let only = call.arguments.first, only.label == nil {
            return only.expression
        }
        throw failure(.wrongArguments, at: position(of: call), item: "arguments of \(name)", alternative: gestureAlternative)
    }

    private func requireLocalCoordinateSpace(_ syntax: ExprSyntax) throws {
        let written = text(of: syntax)
        guard written == ".local" || written == "CoordinateSpace.local" || written == "LocalCoordinateSpace.local" else {
            throw failure(
                .unsupportedMember,
                at: position(of: syntax),
                item: "coordinateSpace \(written)",
                alternative: "use coordinateSpace: .local; programs receive coordinates in their own local space"
            )
        }
    }

    private func gestureFieldExpr(_ index: Int, at: Int32) -> Expr {
        library(.gestureField, [integerConstant(index, at: at)], .double, at: at)
    }

    private func gesturePointCallback(calling action: Variable, at: Int32) -> Expr {
        let function = FunctionDecl(name: "onSpatialTap", position: at)
        function.parent = currentFunction
        function.result = .void
        action.isCaptured = true
        function.captures = [action]
        let point = Expr(.structInit(geometry.point, [gestureFieldExpr(0, at: at), gestureFieldExpr(1, at: at)]), type: pointType, position: at)
        function.body = [.expression(Expr(.closureCall(Expr(.variable(action), type: action.type, position: at), [point]), type: .void, position: at))]
        allFunctions.append(function)
        return Expr(.closure(function), type: function.functionType, position: at)
    }

    private func spatialTapValueCallback(calling action: Variable, at: Int32) -> Expr {
        let function = FunctionDecl(name: "onSpatialTapValue", position: at)
        function.parent = currentFunction
        function.result = .void
        action.isCaptured = true
        function.captures = [action]
        let point = Expr(.structInit(geometry.point, [gestureFieldExpr(0, at: at), gestureFieldExpr(1, at: at)]), type: pointType, position: at)
        let value = Expr(.structInit(spatialTapGestureValueStruct, [point]), type: spatialTapGestureValueType, position: at)
        function.body = [.expression(Expr(.closureCall(Expr(.variable(action), type: action.type, position: at), [value]), type: .void, position: at))]
        allFunctions.append(function)
        return Expr(.closure(function), type: function.functionType, position: at)
    }

    private func dragValueCallback(calling action: Variable, at: Int32) -> Expr {
        let function = FunctionDecl(name: "onDrag", position: at)
        function.parent = currentFunction
        function.result = .void
        action.isCaptured = true
        function.captures = [action]
        let location = Expr(.structInit(geometry.point, [gestureFieldExpr(0, at: at), gestureFieldExpr(1, at: at)]), type: pointType, position: at)
        let startLocation = Expr(.structInit(geometry.point, [gestureFieldExpr(2, at: at), gestureFieldExpr(3, at: at)]), type: pointType, position: at)
        let translation = Expr(.structInit(geometry.size, [gestureFieldExpr(4, at: at), gestureFieldExpr(5, at: at)]), type: sizeType, position: at)
        let predictedLocation = Expr(.structInit(geometry.point, [gestureFieldExpr(6, at: at), gestureFieldExpr(7, at: at)]), type: pointType, position: at)
        let predictedTranslation = Expr(.structInit(geometry.size, [gestureFieldExpr(8, at: at), gestureFieldExpr(9, at: at)]), type: sizeType, position: at)
        let value = Expr(
            .structInit(dragGestureValueStruct, [location, startLocation, translation, predictedLocation, predictedTranslation]),
            type: dragGestureValueType,
            position: at
        )
        function.body = [.expression(Expr(.closureCall(Expr(.variable(action), type: action.type, position: at), [value]), type: .void, position: at))]
        allFunctions.append(function)
        return Expr(.closure(function), type: function.functionType, position: at)
    }
}
