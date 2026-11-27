import EngineDiagnostics
import EngineIR
import SwiftSyntax

let geometryTypeNames: Set<String> = ["CGPoint", "CGSize", "CGRect"]
private let rectNumberMembers = ["minX", "midX", "maxX", "minY", "midY", "maxY", "width", "height"]
let geometryProxyTypeName = "GeometryProxy"
private let geometryProxyAlternative = "read proxy.size, proxy.size.width, proxy.size.height or proxy.frame(in: .local)"
private let geometryMemberAlternative = "use x and y, width and height, origin and size, minX, midX, maxX, minY, midY, maxY, isEmpty, insetBy(dx:dy:), offsetBy(dx:dy:) or contains(_:)"

enum GeometryKind: Int {
    case point
    case size
    case rect
    case proxy
}

final class GeometryTypes {
    let point: StructDecl
    let size: StructDecl
    let rect: StructDecl
    let proxy: StructDecl
    var functions: [FunctionDecl] = []

    init() {
        point = StructDecl(name: "CGPoint")
        point.fields = [
            StructField(name: "x", isMutable: true, type: .double, hasDefault: false),
            StructField(name: "y", isMutable: true, type: .double, hasDefault: false),
        ]
        size = StructDecl(name: "CGSize")
        size.fields = [
            StructField(name: "width", isMutable: true, type: .double, hasDefault: false),
            StructField(name: "height", isMutable: true, type: .double, hasDefault: false),
        ]
        rect = StructDecl(name: "CGRect")
        rect.fields = [
            StructField(name: "origin", isMutable: true, type: .structure(point), hasDefault: false),
            StructField(name: "size", isMutable: true, type: .structure(size), hasDefault: false),
        ]
        proxy = StructDecl(name: "GeometryProxy")
        proxy.fields = [StructField(name: "size", isMutable: false, type: .structure(size), hasDefault: false)]
    }

    func kind(of structure: StructDecl) -> GeometryKind? {
        if structure === point { return .point }
        if structure === size { return .size }
        if structure === rect { return .rect }
        if structure === proxy { return .proxy }
        return nil
    }
}

extension Resolver {
    var geometry: GeometryTypes {
        if let geometryTypes { return geometryTypes }
        let made = GeometryTypes()
        geometryTypes = made
        for structure in [made.point, made.size] {
            members[ObjectIdentifier(structure)] = NominalMembers()
            equatableDeclarations[ObjectIdentifier(structure)] = EquatableDeclaration(position: 0, requiresHashable: false)
        }
        members[ObjectIdentifier(made.rect)] = NominalMembers()
        equatableDeclarations[ObjectIdentifier(made.rect)] = EquatableDeclaration(position: 0, requiresHashable: false)
        for structure in [made.point, made.size, made.rect] {
            members[ObjectIdentifier(structure)]?.staticProperties["zero"] = zeroGetter(for: structure)
        }
        members[ObjectIdentifier(made.rect)]?.staticMethods["=="] = [rectEquality(made.rect)]
        members[ObjectIdentifier(made.proxy)] = NominalMembers()
        return made
    }

    func isGeometryName(_ name: String) -> Bool {
        geometryTypeNames.contains(name) && isUnshadowedLibraryName(name)
    }

    func geometryType(named name: String) -> TypeRef? {
        if name == geometryProxyTypeName, isUnshadowedGeometryName(name) { return proxyType }
        guard isGeometryName(name) else { return nil }
        switch name {
        case "CGPoint": return .structure(geometry.point)
        case "CGSize": return .structure(geometry.size)
        default: return .structure(geometry.rect)
        }
    }

    func geometryKind(of type: TypeRef) -> GeometryKind? {
        guard let geometryTypes, case .structure(let structure) = solver.shallow(type) else { return nil }
        return geometryTypes.kind(of: structure)
    }

    var pointType: TypeRef { .structure(geometry.point) }
    var sizeType: TypeRef { .structure(geometry.size) }
    var rectType: TypeRef { .structure(geometry.rect) }
    var proxyType: TypeRef { .structure(geometry.proxy) }

    func isUnshadowedGeometryName(_ name: String) -> Bool {
        isUnshadowedLibraryName(name)
    }

    private func zeroGetter(for structure: StructDecl) -> FunctionDecl {
        let function = FunctionDecl(name: "zero", position: 0)
        function.parent = main
        function.result = .structure(structure)
        function.body = [.returnValue(zeroValue(of: structure, at: 0), position: 0)]
        geometryTypes?.functions.append(function)
        return function
    }

    private func zeroValue(of structure: StructDecl, at: Int32) -> Expr {
        let fields = structure.fields.map { field -> Expr in
            if case .structure(let inner) = field.type { return zeroValue(of: inner, at: at) }
            return Expr(.floatLiteral(0), type: .double, position: at)
        }
        return Expr(.structInit(structure, fields), type: .structure(structure), position: at)
    }

    private func rectEquality(_ rect: StructDecl) -> FunctionDecl {
        let function = FunctionDecl(name: "==", position: 0)
        function.parent = main
        let type = TypeRef.structure(rect)
        let lhs = Variable(name: "lhs", isMutable: false, type: type, owner: function)
        let rhs = Variable(name: "rhs", isMutable: false, type: type, owner: function)
        function.parameters = [Parameter(label: nil, variable: lhs, defaultValue: nil), Parameter(label: nil, variable: rhs, defaultValue: nil)]
        function.result = .bool
        let compared = library(.rectEqual, [Expr(.variable(lhs), type: type, position: 0), Expr(.variable(rhs), type: type, position: 0)], .bool, at: 0)
        function.body = [.returnValue(compared, position: 0)]
        geometryTypes?.functions.append(function)
        return function
    }

    func geometryCall(_ name: String, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        guard isGeometryName(name) else { return nil }
        let labels = callArguments.items.map(\.label)
        switch (name, labels) {
        case (_, []):
            let structure = try geometryStructure(name)
            return zeroValue(of: structure, at: at)
        case ("CGPoint", ["x", "y"]):
            return Expr(.structInit(geometry.point, try geometryNumbers(callArguments, at: at)), type: pointType, position: at)
        case ("CGSize", ["width", "height"]):
            return Expr(.structInit(geometry.size, try geometryNumbers(callArguments, at: at)), type: sizeType, position: at)
        case ("CGRect", ["x", "y", "width", "height"]):
            let numbers = try geometryNumbers(callArguments, at: at)
            return rectValue(origin: Expr(.structInit(geometry.point, Array(numbers[0..<2])), type: pointType, position: at),
                             size: Expr(.structInit(geometry.size, Array(numbers[2..<4])), type: sizeType, position: at), at: at)
        case ("CGRect", ["origin", "size"]):
            let origin = try geometryArgument(callArguments.items[0].value, type: pointType)
            let size = try geometryArgument(callArguments.items[1].value, type: sizeType)
            return rectValue(origin: origin, size: size, at: at)
        default:
            throw failure(
                .unsupportedMember,
                at: at,
                item: "\(name)(\(labelList(callArguments)))",
                alternative: "write CGPoint(x:y:), CGSize(width:height:), CGRect(x:y:width:height:), CGRect(origin:size:) or .zero"
            )
        }
    }

    private func geometryStructure(_ name: String) throws -> StructDecl {
        switch name {
        case "CGPoint": geometry.point
        case "CGSize": geometry.size
        default: geometry.rect
        }
    }

    func rectValue(origin: Expr, size: Expr, at: Int32) -> Expr {
        Expr(.structInit(geometry.rect, [origin, size]), type: rectType, position: at)
    }

    func geometryArgument(_ syntax: ExprSyntax, type: TypeRef) throws -> Expr {
        try coerce(try expression(syntax, expected: type), to: type, syntax: syntax)
    }

    func geometryNumbers(_ callArguments: CallArguments, at: Int32) throws -> [Expr] {
        let values = try callArguments.items.map { try expression($0.value, expected: .double) }
        let usesIntegers = values.contains { solver.shallow($0.type) == .int && !isIntegerLiteralValue($0) }
        guard usesIntegers else {
            return try zip(values, callArguments.items).map { try coerce($0, to: .double, syntax: $1.value) }
        }
        return try zip(values, callArguments.items).map { value, argument in
            guard solver.shallow(value.type) == .int || isIntegerLiteralValue(value) else {
                throw failure(
                    .typeMismatch,
                    at: argument.position,
                    item: "argument \(argument.label ?? "_") of type \(solver.describe(value.type)) beside Int arguments",
                    alternative: "pass all Int values or all Double values, as in Double(count)"
                )
            }
            let integer = try coerce(value, to: .int, syntax: argument.value)
            return Expr(.builtin(.numericConversion, [integer]), type: .double, position: argument.position)
        }
    }

    private func isIntegerLiteralValue(_ value: Expr) -> Bool {
        if case .integerLiteral = value.kind { return true }
        return false
    }

    func isGeometryNumber(_ value: Expr) -> Bool {
        switch value.kind {
        case .field(let owner, _):
            return [.point, .size, .rect].contains(geometryKind(of: owner.type))
        case .builtin(.library(.rectNumber), _):
            return true
        default:
            return false
        }
    }

    func geometryMember(_ name: String, base: Expr, at: Int32) throws -> Expr? {
        guard let kind = geometryKind(of: base.type) else { return nil }
        if case .structure(let structure) = solver.shallow(base.type), structure.fields.contains(where: { $0.name == name }) {
            return nil
        }
        if kind == .proxy {
            throw failure(.unsupportedMember, at: at, item: "GeometryProxy.\(name)", alternative: geometryProxyAlternative)
        }
        guard kind == .rect else {
            throw failure(.unsupportedMember, at: at, item: "\(typeName(of: base.type)).\(name)", alternative: geometryMemberAlternative)
        }
        if let selector = rectNumberMembers.firstIndex(of: name) {
            return library(.rectNumber, [base, integerConstant(selector, at: at)], .double, at: at)
        }
        if name == "isEmpty" {
            return library(.rectIsEmpty, [base], .bool, at: at)
        }
        throw failure(.unsupportedMember, at: at, item: "CGRect.\(name)", alternative: geometryMemberAlternative)
    }

    func geometryMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        guard let kind = geometryKind(of: base.type) else { return nil }
        let labels = callArguments.items.map(\.label)
        switch (kind, name, labels) {
        case (.rect, "insetBy", ["dx", "dy"]), (.rect, "offsetBy", ["dx", "dy"]):
            let amounts = try geometryNumbers(callArguments, at: at)
            return library(.rectTransform, [base, amounts[0], amounts[1], integerConstant(name == "insetBy" ? 0 : 1, at: at)], rectType, at: at)
        case (.rect, "contains", [nil]):
            let point = try geometryArgument(callArguments.items[0].value, type: pointType)
            return library(.rectContainsPoint, [base, point], .bool, at: at)
        case (.proxy, "frame", ["in"]) where isLocalCoordinateSpace(callArguments.items[0].value):
            let size = Expr(.field(base, 0), type: sizeType, position: at)
            return rectValue(origin: zeroValue(of: geometry.point, at: at), size: size, at: at)
        case (.proxy, _, _):
            throw failure(.unsupportedMember, at: at, item: "GeometryProxy.\(name)(\(labelList(callArguments)))", alternative: geometryProxyAlternative)
        default:
            throw failure(.unsupportedMember, at: at, item: "\(typeName(of: base.type)).\(name)(\(labelList(callArguments)))", alternative: geometryMemberAlternative)
        }
    }

    private func isLocalCoordinateSpace(_ syntax: ExprSyntax) -> Bool {
        guard let member = syntax.as(MemberAccessExprSyntax.self) else { return false }
        return member.base == nil && member.declName.baseName.text == "local" && member.declName.argumentNames == nil
    }

    func describedGeometry(_ value: Expr) throws -> Expr {
        guard let kind = geometryKind(of: value.type) else { return value }
        if kind == .proxy {
            throw failure(.unsupportedSyntax, at: value.position, item: "a GeometryProxy printed or interpolated", alternative: "print proxy.size or one of its numbers")
        }
        return library(.geometryDescription, [integerConstant(kind.rawValue, at: value.position), value], .string, at: value.position)
    }
}
