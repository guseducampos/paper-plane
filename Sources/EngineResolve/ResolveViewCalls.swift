import Foundation
import EngineDiagnostics
import EngineIR
import SwiftSyntax

let smallestAdaptiveGridMinimum = 1.0

extension Resolver {
    func viewExpression(_ syntax: ExprSyntax) throws -> (expression: Expr, concreteType: String?) {
        viewDepth += 1
        defer { viewDepth -= 1 }
        let at = position(of: syntax)
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        if let part = try styleConfigurationPart(syntax) {
            return (part, nil)
        }
        if let image = loadedImagePart(syntax) {
            return (image, "Image")
        }
        if isColorViewValue(syntax) {
            let color = try valueExpressionNode(syntax, type: "Color", root: .qualified)
            return (Expr(.view(api: colorViewAPI, arguments: [color]), type: .view, position: at), "Color")
        }
        if let text = try textValueView(syntax) {
            return (Expr(text.kind, type: .view, position: at), textValueType)
        }
        if let search = try contentUnavailableSearch(syntax, at: at) {
            return (search, "ContentUnavailableView")
        }
        if isColorValueView(syntax) {
            let color = try expression(syntax)
            return (Expr(.view(api: colorViewAPI, arguments: [color]), type: .view, position: at), "Color")
        }
        if let inner = parenthesizedView(syntax) {
            return try viewExpression(inner)
        }
        if let folded = try viewTernaryFold(syntax) {
            return try viewTernary(folded, at: at)
        }
        if isViewHelperReference(syntax), let helper = try viewHelperCall(syntax) {
            if isInsideButton, let function = helperFunction(of: helper) {
                helpersInsideButtons.append((function, at))
            }
            nextViewSite += 1
            return (Expr(.viewScope(site: nextViewSite, helper), type: .view, position: at), nil)
        }
        if let received = receivedView(syntax) {
            return (received, nil)
        }
        try rejectErasedViewTypeArguments(syntax)
        if let placed = try erasedViewPlacement(syntax) {
            return (placed, nil)
        }
        if let path = try pathValueView(syntax) {
            return (path, pathTypeName)
        }
        if let shape = try customShapeValueView(syntax) {
            return (shape, transformedShapeTypeName)
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self) else {
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax)) in a view builder")
        }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self) {
            return try modifier(member, call, at: at)
        }
        guard let callee = call.calledExpression.as(DeclReferenceExprSyntax.self), callee.argumentNames == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax)) in a view builder")
        }
        if callee.baseName.text == "Color", isUnshadowedTypeName("Color"), let color = try systemColor(call, at: at) {
            return (Expr(.view(api: colorViewAPI, arguments: [color]), type: .view, position: at), "Color")
        }
        let name = callee.baseName.text
        if isPathName(name), let path = try pathCall(name, try arguments(of: call), at: at) {
            return (pathView(path, at: at), pathTypeName)
        }
        if let implicit = try implicitSelfModifier(name, call, at: at) {
            return implicit
        }
        if isMixedViewName(name) {
            let view = try mixedViewInitializer(name, try arguments(of: call), at: at) { try childView($0, call, at: at) }
            return (view, childViewTypePrefix + name)
        }
        if lookup(name) == nil, visibleGlobalFunctions(name) == nil, let structure = structNamed(name), isShapeStruct(structure) {
            let value = try structInitializerCall(structure, call, at: at)
            return (try customShapeView(value, of: structure, at: at), transformedShapeTypeName)
        }
        if lookup(name) == nil, visibleGlobalFunctions(name) == nil, let structure = structNamed(name),
           viewStructs[ObjectIdentifier(structure)] != nil {
            try rejectGlobalShadowedByViewMember(name, at: at)
            return (try childView(structure, call, at: at), childViewTypePrefix + name)
        }
        if isShadowedByProgram(name) || visibleGlobalFunctions(name) != nil {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) used as a view", alternative: "use a SwiftUI view")
        }
        if name == "ForEach" {
            return (try forEachView(call, at: at), name)
        }
        if name == "GeometryReader", isUnshadowedTypeName(name) {
            return (try geometryReader(call, at: at), name)
        }
        if name == "Canvas", isUnshadowedTypeName(name) {
            return (try canvasView(call, at: at), name)
        }
        if name == "MetalShaderView", isUnshadowedTypeName(name) {
            return (try metalShaderView(call, at: at), name)
        }
        if name == "ScrollViewReader", isUnshadowedTypeName(name) {
            return (try scrollViewReader(call, at: at), name)
        }
        if name == "TextField", isFormattedTextField(call) {
            return (try formattedTextField(call, at: at), name)
        }
        if name == "List", isLinkSelectingList(call) {
            return (try linkSelectionList(call, at: at), name)
        }
        if name == "List", call.arguments.contains(where: { $0.label?.text == "selection" }) {
            return (try selectionList(call, at: at), name)
        }
        if name == "List", let first = call.arguments.first, first.label == nil, let rows = call.trailingClosure,
           rows.signature != nil || shorthandParameterCount(rows) > 0 {
            return (insideList(try listOverData(call, at: at), at: at), name)
        }
        if name == "Chart", importsCharts, let first = call.arguments.first, first.label == nil {
            return (try chartOverData(call, at: at), name)
        }
        if name == "NavigationStack" {
            return (try navigationStack(call, at: at), name)
        }
        if name == "Link", isUnshadowedTypeName(name) {
            return (try linkView(call, at: at), name)
        }
        if name == "NavigationLink" {
            if let selectionRow = try splitColumnLink(call, at: at) {
                return (selectionRow, name)
            }
            return (try navigationLink(call, at: at), name)
        }
        if name == "NavigationSplitView" {
            return (try navigationSplitView(call, at: at), name)
        }
        if name == "Picker" {
            return (try picker(call, at: at), name)
        }
        if name == "DatePicker" {
            return (try datePicker(call, at: at), name)
        }
        if name == "Text", isDateText(call) {
            return (try dateText(call, at: at), "DateText")
        }
        if name == "TabView" {
            return (try tabView(call, at: at), name)
        }
        if name == "AsyncImage", isUnshadowedTypeName(name) {
            return (try asyncImage(call, at: at), name)
        }
        if name == "Tab" {
            throw failure(.unsupportedSyntax, at: at, item: "Tab outside a TabView", alternative: "put each Tab directly inside TabView { }")
        }
        if name == "EditButton", platform == .macOS {
            throw unavailableOnPlatform("view EditButton", alternative: "delete and move rows with ForEach's onDelete and onMove, which macOS offers without an edit mode", at: at)
        }
        if let alternative = navigationViewAlternatives[name] {
            throw failure(.unsupportedType, at: at, item: "view \(name)", alternative: alternative)
        }
        if name == "ColorPicker", isUnshadowedTypeName(name) {
            throw failure(
                .unsupportedType,
                at: at,
                item: "view ColorPicker, whose system color panel on macOS and picker sheet on iOS open outside the program's bounds",
                alternative: "offer a few colors as buttons that set a Color in @State"
            )
        }
        if let alternative = pendingViewAlternatives[name], name != "Path" || !call.arguments.isEmpty || call.trailingClosure != nil {
            throw failure(.unsupportedType, at: at, item: "view \(name), which the engine does not support yet", alternative: alternative)
        }
        let candidates = importedAPIs("\(name).init").filter { !$0.isValueOnly }
        if !candidates.isEmpty, candidates.allSatisfy({ $0.availability.version(on: platform) == nil }) {
            if let leftOut = leftOutOnMacOS("view \(name)", key: name, at: at) { throw leftOut }
            throw unavailableOnPlatform("view \(name)", alternative: platformAlternatives[name] ?? "use a view that \(platform.rawValue) has", at: at)
        }
        if name == "ContentUnavailableView", call.trailingClosure == nil {
            return (try contentUnavailableView(call, candidates: candidates, at: at), name)
        }
        if candidates.contains(where: \.isChartContent) {
            throw failure(.unsupportedSyntax, at: at, item: "chart content \(name) outside a Chart", alternative: "put it inside Chart { }")
        }
        guard !candidates.isEmpty else {
            if chartsTypeNames.contains(name) {
                throw failure(.unknownName, at: at, item: name, alternative: "import Charts")
            }
            try requireVisibleTopLevelName(name, at: at)
            throw failure(.unsupportedType, at: at, item: "view \(name)", alternative: capabilityNameAlternative(name))
        }
        if name == "Button", isInsideButton {
            throw failure(.unsupportedSyntax, at: at, item: "Button inside a Button", alternative: "put the buttons side by side")
        }
        let built = try controlWithAnimatedBinding(call, at: at) {
            try controlWithComputedBinding(call, at: at) {
                let values = try viewArguments(call, candidates: candidates)
                let api = try select(candidates, values, item: "\(name) arguments", at: at)
                let wasInsideButton = isInsideButton
                isInsideButton = isInsideButton || name == "Button"
                defer { isInsideButton = wasInsideButton }
                return try view(api, receiver: nil, values, at: at)
            }
        }
        return (name == "List" ? insideList(built, at: at) : built, name)
    }

    private func modifier(
        _ member: MemberAccessExprSyntax,
        _ call: FunctionCallExprSyntax,
        at: Int32
    ) throws -> (expression: Expr, concreteType: String?) {
        let name = member.declName.baseName.text
        guard member.declName.argumentNames == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "compound name \(text(of: member.declName))")
        }
        guard let baseSyntax = member.base else {
            throw failure(.unsupportedSyntax, at: at, item: "modifier .\(name) without a view")
        }
        if let baseIdentifier = baseSyntax.as(DeclReferenceExprSyntax.self),
           baseIdentifier.baseName.text == capabilityModuleName,
           importsCapabilities,
           name == "MetalShaderView" {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "module-qualified name \(capabilityModuleName).\(name)",
                alternative: "write \(name) directly"
            )
        }
        if let owner = try typeReference(baseSyntax) {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "view \(typeName(of: owner)).\(name) written with its outer type",
                alternative: "use it unqualified inside \(typeName(of: owner)), or declare it at the top level"
            )
        }
        if isListEditingModifier(name) {
            return (try listEditing(member, call, at: at), nil)
        }
        if name == "environment", let object = environmentObjectArgument(call) {
            return (try environmentObjectScope(baseSyntax, object: object, at: at), nil)
        }
        let loadedImageReadsBefore = loadedImagePartReads
        let base = try viewExpression(baseSyntax)
        if loadedImagePartReads > loadedImageReadsBefore {
            try rejectLoadedImageThroughUserModifier(name, at: at)
        }
        return try appliedModifier(name, base: base, call: call, at: at)
    }

    func appliedModifier(
        _ name: String,
        base: (expression: Expr, concreteType: String?),
        call: FunctionCallExprSyntax,
        at: Int32
    ) throws -> (expression: Expr, concreteType: String?) {
        if let extensionMethod = try viewExtensionCall(name, receiver: base.expression, call: call, at: at) {
            return (extensionMethod, nil)
        }
        let isOwnMember = base.concreteType
            .flatMap { $0.hasPrefix(childViewTypePrefix) ? structNamed(String($0.dropFirst(childViewTypePrefix.count))) : nil }
            .map { hasMember(name, on: .structure($0)) } == true
        if !isOwnMember {
            try rejectModifierOutsideLoadedImageScope(name, at: at)
        }
        if name == "onChange" {
            return (try changeObserver(receiver: base.expression, call: call, at: at), nil)
        }
        if name == "focused" {
            return (try focusSite(receiver: base.expression, call: call, at: at), nil)
        }
        if name == "searchable" {
            return (try searchable(receiver: base.expression, call: call, at: at), nil)
        }
        if name == "toolbar" {
            return (try withinLazyContent { try toolbar(receiver: base.expression, call: call, at: at) }, nil)
        }
        if name == "navigationDestination" {
            return (try withinLazyContent { try navigationDestination(receiver: base.expression, call: call, at: at) }, nil)
        }
        if name == "navigationTitle" || name == "navigationSubtitle" {
            return (try navigationTitle(receiver: base.expression, call: call, name: name, at: at), nil)
        }
        if name == "indexViewStyle", !isOwnMember, let style = try pageIndexStyle(receiver: base.expression, call: call, at: at) {
            return (style, nil)
        }
        if name == "tabViewStyle" {
            let style = call.arguments.first.map { text(of: $0.expression) } ?? ""
            if platform == .macOS, style == ".page" || style.hasPrefix(".page(") || style.hasPrefix("PageTabViewStyle") {
                throw unavailableOnPlatform("tabViewStyle(\(style))", alternative: "use the default TabView style, or step through pages with buttons", at: at)
            }
        }
        if platform == .macOS, name == "listStyle", let style = call.arguments.first.map({ text(of: $0.expression) }), [".insetGrouped", ".grouped"].contains(style) {
            throw unavailableOnPlatform("listStyle(\(style))", alternative: "use .inset, .sidebar or .plain", at: at)
        }
        if name == "environment", let key = call.arguments.first?.expression.as(KeyPathExprSyntax.self), text(of: key) == "\\.editMode" {
            if platform == .macOS {
                throw unavailableOnPlatform("environment value \\.editMode", alternative: "leave it out; macOS lists delete and move rows without an edit mode", at: at)
            }
            throw failure(.unsupportedMember, at: at, item: "environment value \\.editMode", alternative: "put an EditButton in the toolbar, which switches the list's edit mode itself")
        }
        if name == "statusBarHidden", platform == .iOS {
            throw failure(
                .unsupportedMember,
                at: at,
                item: "view modifier statusBarHidden, which would hide the host app's status bar, outside the program's bounds",
                alternative: "leave it out; the host owns the status bar"
            )
        }
        if platform == .macOS, let alternative = unavailableOnMacOSModifiers[name] {
            if let leftOut = leftOutOnMacOS("view modifier \(name)", key: name, at: at) { throw leftOut }
            throw unavailableOnPlatform("view modifier \(name)", alternative: alternative, at: at)
        }
        if platform == .iOS, let alternative = deprecatedOnIOSModifiers[name] {
            throw failure(.unsupportedMember, at: at, item: "view modifier \(name), which is deprecated", alternative: alternative)
        }
        if name == "animation", call.arguments.contains(where: { $0.label?.text == "value" }) {
            return (try animationObserver(receiver: base.expression, call: call, at: at), nil)
        }
        let ownType = base.concreteType.flatMap { concreteTypesWithOwnMethods.contains($0) ? $0 : nil }
        let textCandidates = ownType.map { type in importedAPIs("\(type).\(name)").filter { $0.isText || $0.isImage } } ?? []
        let viewCandidates = name == "transition" ? importedAPIs("View.transition").filter(\.isCallable) : importedAPIs("View.\(name)")
        if presentationModifierNames.contains(name), !isOwnMember {
            return (try withinLazyContent {
                try presentationWithComputedBinding(call, at: at) {
                    try presentationModifier(receiver: base.expression, call: call, name: name, at: at)
                }
            }, nil)
        }
        if name == "onTapGesture", !isOwnMember, isSpatialTapGestureCall(call) {
            return (try spatialTapGestureModifier(receiver: base.expression, call: call, at: at), nil)
        }
        if name == "gesture", !isOwnMember {
            return (try gestureModifier(receiver: base.expression, call: call, mode: 0, at: at), nil)
        }
        if name == "simultaneousGesture", !isOwnMember {
            return (try gestureModifier(receiver: base.expression, call: call, mode: 1, at: at), nil)
        }
        if name == "task", !isOwnMember {
            return (try taskModifier(receiver: base.expression, call: call, at: at), nil)
        }
        if name == "onReceive", !isOwnMember {
            return (try timerReceiver(receiver: base.expression, call: call, at: at), nil)
        }
        if name == "keyboardType" || name == "textContentType", !isOwnMember {
            return (try textInputModifier(receiver: base.expression, call: call, name: name, at: at), nil)
        }
        if name == "modifier", !isOwnMember, let applied = try viewModifierApplication(receiver: base.expression, call: call, at: at) {
            return (applied, nil)
        }
        if !isOwnMember, let styled = try customStyleModifier(name, receiver: base.expression, call: call, at: at) {
            return (styled, nil)
        }
        if name == "textSelection", !isOwnMember {
            return (try textSelectionModifier(receiver: base.expression, call: call, at: at), nil)
        }
        if name == "toolbarBackground", platform == .iOS, !isOwnMember {
            return (try toolbarBackgroundModifier(receiver: base.expression, call: call, at: at), nil)
        }
        if let axis = axisModifierNames[name], importsCharts, !isOwnMember, call.trailingClosure != nil {
            return (try axisMarks(receiver: base.expression, call: call, name: name, axis: axis, at: at), nil)
        }
        if let axis = chartSelectionNames[name], importsCharts, !isOwnMember, isChartValueSelection(call) {
            return (try chartSelection(receiver: base.expression, call: call, name: name, axis: axis, at: at), nil)
        }
        if let axis = chartScaleNames[name], importsCharts, !isOwnMember, isChartScaleDomain(call) {
            return (try chartScaleDomain(receiver: base.expression, call: call, name: name, axis: axis, at: at), nil)
        }
        if let side = chartDecorationNames[name], importsCharts, !isOwnMember {
            return (try chartDecoration(receiver: base.expression, call: call, name: name, side: side, at: at), nil)
        }
        if name == "refreshable", !isOwnMember {
            return (try refreshableModifier(receiver: base.expression, call: call, at: at), nil)
        }
        if name == "tag", !isOwnMember {
            return (try taggedView(receiver: base.expression, call: call, at: at), nil)
        }
        if name == "id", !isOwnMember {
            return (try identifiedView(receiver: base.expression, call: call, at: at), nil)
        }
        if !isOwnMember, isShapeReceiver(base.concreteType), let transformed = try shapeTransform(name, receiver: base.expression, call: call, at: at) {
            return transformed
        }
        let shapeCandidates = shapeMemberCandidates(name, receiver: base.concreteType)
        if !shapeCandidates.isEmpty {
            let values = try viewArguments(call, candidates: shapeCandidates)
            let api = try select(shapeCandidates, values, item: "\(name) arguments", at: at)
            return (try view(api, receiver: base.expression, values, at: at), nil)
        }
        let isDeclaredOnReceiver = isOwnMember || base.concreteType.flatMap { swiftUIConcreteMethods[$0] }?.contains(name) == true
        guard !textCandidates.isEmpty || !viewCandidates.isEmpty, name != "init", !isDeclaredOnReceiver else {
            if !isDeclaredOnReceiver, name.hasPrefix("presentation"), platform == .iOS {
                throw failure(
                    .unsupportedMember,
                    at: at,
                    item: "view modifier \(name), which the engine does not bridge yet",
                    alternative: "leave it out; the sheet opens at its full height"
                )
            }
            if !isDeclaredOnReceiver, name.hasPrefix("presentation") {
                throw failure(
                    .unsupportedMember,
                    at: at,
                    item: "view modifier \(name), which is not available in the engine's sheet",
                    alternative: "leave it out; the engine sizes its sheet to the content, inside the program's bounds"
                )
            }
            if !isDeclaredOnReceiver, !importsCharts, name.hasPrefix("chart") {
                throw failure(.unsupportedMember, at: at, item: "view modifier \(name), which Swift Charts declares", alternative: "add import Charts")
            }
            if !isDeclaredOnReceiver, excludedModifierPrefixes.contains(where: name.hasPrefix) {
                throw failure(
                    .unsupportedMember,
                    at: at,
                    item: "view modifier \(name), which the engine leaves out on purpose for every interpreted view",
                    alternative: "leave it out"
                )
            }
            throw failure(.unsupportedMember, at: at, item: "view modifier \(name)", alternative: isDeclaredOnReceiver ? nil : pendingModifierAlternatives[name])
        }
        let values = try viewArguments(call, candidates: textCandidates + viewCandidates)
        let api: ViewAPI
        let textOnThisSystem = textCandidates.filter(isOnThisSystem)
        let viewHasNoMatch = !viewCandidates.contains { match($0, values) != nil }
        if textOnThisSystem.contains(where: { match($0, values) != nil })
            || (viewHasNoMatch && textCandidates.contains { match($0, values) != nil }) {
            api = try select(textCandidates, values, item: "\(name) arguments", at: at)
        } else {
            api = try select(viewCandidates, values, item: "\(name) arguments", at: at)
        }
        return (try view(api, receiver: base.expression, values, at: at), api.isText ? "Text" : api.isImage ? "Image" : nil)
    }

    private func shapeMemberCandidates(_ name: String, receiver: String?) -> [ViewAPI] {
        guard let receiver, isShapeReceiver(receiver) else { return [] }
        let isInsettable = swiftUIShapeTypes[receiver] == true
        return importedAPIs("Shape.\(name)") + (isInsettable ? importedAPIs("InsettableShape.\(name)") : [])
    }

    func staticShapeName(_ syntax: ExprSyntax) -> (name: String, call: FunctionCallExprSyntax?)? {
        if let member = syntax.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.argumentNames == nil {
            let name = member.declName.baseName.text
            return staticShapeNames.contains(name) ? (name, nil) : nil
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(MemberAccessExprSyntax.self),
              callee.base == nil, callee.declName.argumentNames == nil, call.trailingClosure == nil else {
            return nil
        }
        let name = callee.declName.baseName.text
        return staticShapeNames.contains(name) ? (name, call) : nil
    }

    func staticShapeProperty(_ name: String) -> ViewAPI? {
        let candidates = swiftUIShapeTypes.keys.flatMap { importedAPIs("\($0).\(name)") }.filter { $0.isStaticMember && $0.isProperty }
        guard candidates.count == 1, let only = candidates.first, only.isCallable else { return nil }
        return only
    }

    private func staticShape(_ syntax: ExprSyntax, at: Int32) throws -> (expression: Expr, concreteType: String?)? {
        guard let (name, call) = staticShapeName(syntax) else { return nil }
        let candidates = swiftUIShapeTypes.keys.sorted().flatMap { importedAPIs("\($0).\(name)") }
            .filter { $0.isStaticMember && $0.isProperty == (call == nil) }
        guard let call else {
            guard candidates.count == 1, let only = candidates.first, only.isCallable else {
                throw failure(.unsupportedMember, at: at, item: "shape .\(name)")
            }
            try requireAvailable(only, at: at)
            return (Expr(.view(api: only.id, arguments: []), type: .view, position: at), only.owner)
        }
        let values = try viewArguments(call, candidates: candidates)
        let api = try select(candidates, values, item: ".\(name) arguments", at: at)
        return (try view(api, receiver: nil, values, at: at), api.owner)
    }

    func isShapeExpression(_ syntax: ExprSyntax) -> Bool {
        if staticShapeName(syntax)?.call != nil { return true }
        if let call = syntax.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self),
           let base = member.base, isShapeReturningMethod(member.declName.baseName.text, call) {
            return isShapeExpression(base)
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self), let reference = call.calledExpression.as(DeclReferenceExprSyntax.self),
              reference.argumentNames == nil else {
            return false
        }
        let name = reference.baseName.text
        if lookup(name) == nil, visibleGlobalFunctions(name) == nil, let structure = structNamed(name), isShapeStruct(structure) {
            return true
        }
        return swiftUIShapeTypes[name] != nil && isUnshadowedTypeName(name)
    }

    func shapeArgument(_ syntax: ExprSyntax, at: Int32) throws -> Expr {
        try shapeArgument(syntax, insettable: false, at: at)
    }

    func shapeArgument(_ syntax: ExprSyntax, insettable: Bool, at: Int32) throws -> Expr {
        let resolved = try staticShape(syntax, at: at) ?? viewExpression(syntax)
        if insettable, let type = resolved.concreteType, swiftUIShapeTypes[type] != true {
            throw failure(.unsupportedMember, at: at, item: "shape \(text(of: syntax)), which is not insettable")
        }
        guard isShapeReceiver(resolved.concreteType) else {
            throw failure(.unsupportedMember, at: at, item: "shape \(text(of: syntax))", alternative: "pass a shape such as Circle() or RoundedRectangle(cornerRadius: 8)")
        }
        return resolved.expression
    }

    func probeShape(_ syntax: ExprSyntax, insettable: Bool = false) -> Bool {
        let key = ValueProbeKey(id: syntax.id, type: insettable ? "InsettableShape" : "Shape", root: .any)
        if let known = valueProbeResults[key] { return known }
        let speculation = beginSpeculation()
        defer { endSpeculation() }
        let wasProbing = isProbingValues
        isProbingValues = true
        defer {
            undo(speculation)
            isProbingValues = wasProbing
        }
        let result = (try? shapeArgument(syntax, insettable: insettable, at: position(of: syntax))) != nil
        valueProbeResults[key] = result
        return result
    }

    func viewArguments(_ call: FunctionCallExprSyntax, candidates: [ViewAPI]) throws -> [ViewCallArgument] {
        if !call.additionalTrailingClosures.isEmpty, call.trailingClosure == nil {
            throw failure(.unsupportedSyntax, at: position(of: call), item: "labeled trailing closures without a first one")
        }
        let hasLocalizedOverload = candidates.contains { api in api.parameters.contains { $0.kind == .localizedKey || $0.kind == .localizedResource } }
        let takesRange = candidates.contains { api in api.parameters.contains { $0.kind == .intRange || $0.kind == .doubleRange } }
        let takesView = candidates.contains { api in api.parameters.contains { $0.kind == .viewValue } }
        let takesColors = candidates.contains { api in
            api.parameters.contains { $0.kind == .valueArray || ($0.kind == .value && $0.valueType.map(swiftUIOptionSetTypes.contains) == true) }
        }
        let outerContext = viewArgumentContext
        defer { viewArgumentContext = outerContext }
        let owner = call.calledExpression.as(MemberAccessExprSyntax.self).map { ".\($0.declName.baseName.text)" }
            ?? text(of: call.calledExpression)
        let lowering = try formatLowering(call, owner: owner)
        var values = try call.arguments.enumerated().compactMap { index, argument -> ViewCallArgument? in
            if let lowering, index == lowering.formatIndex { return nil }
            if let lowering, index == lowering.valueIndex {
                return ViewCallArgument(label: argument.label?.text, syntax: argument.expression, value: .resolved(lowering.value))
            }
            viewArgumentContext = (owner, argument.label?.text)
            return ViewCallArgument(
                label: argument.label?.text,
                syntax: argument.expression,
                value: try classify(
                    argument.expression,
                    hasLocalizedOverload: hasLocalizedOverload,
                    takesRange: takesRange,
                    takesView: takesView,
                    takesColors: takesColors,
                    convertsSubstring: hasLocalizedParameter(labeled: argument.label?.text, in: candidates)
                )
            )
        }
        if let closure = call.trailingClosure {
            values.append(ViewCallArgument(label: nil, syntax: ExprSyntax(closure), value: .closure(closure), isTrailing: true))
        }
        for extra in call.additionalTrailingClosures {
            values.append(ViewCallArgument(label: extra.label.text, syntax: ExprSyntax(extra.closure), value: .closure(extra.closure)))
        }
        return values
    }

    private func hasLocalizedParameter(labeled label: String?, in candidates: [ViewAPI]) -> Bool {
        candidates.contains { api in
            api.parameters.contains { ($0.kind == .localizedKey || $0.kind == .localizedResource) && $0.label == label }
        }
    }

    func view(_ api: ViewAPI, receiver: Expr?, _ values: [ViewCallArgument], at: Int32) throws -> Expr {
        var arguments: [Expr?] = receiver.map { [$0] } ?? []
        var groupOrder: [String] = []
        var groups: [String: [(label: String?, value: Expr)]] = [:]
        for (parameter, argument) in zip(api.parameters, bound(api, values) ?? []) {
            let value = try argument.map { try viewArgument($0, parameter: parameter, at: at) }
            if let group = parameter.group, let value {
                if groups[group] == nil { groupOrder.append(group) }
                groups[group, default: []].append((parameter.label, value))
            }
            arguments.append(value)
        }
        for group in groupOrder {
            try unifyPlotted(groups[group] ?? [], group: group, at: at)
        }
        try rejectTextSectorAngles(api, labeled: zip(api.parameters.map(\.label), arguments.suffix(api.parameters.count)), at: at)
        try rejectDatesOutsidePositions(api, parameters: zip(api.parameters, arguments.suffix(api.parameters.count)))
        try requireAvailable(api, at: at)
        if !isProbingValues, let ordered = swiftUIOrderedNumberParameters["\(api.owner).\(api.name)"] {
            try requireOrderedLiterals(api, arguments: arguments, receiverCount: receiver == nil ? 0 : 1, ordered: ordered, at: at)
        }
        if !isProbingValues, api.owner == "GridItem.Size", api.name == "adaptive" {
            try requireAdaptiveMinimum(api, arguments: arguments, at: at)
        }
        if !isProbingValues, api.owner == "GridItem", api.name == "init" {
            try rejectSpacingThatCancelsAnAdaptiveMinimum(api, arguments: arguments, at: at)
        }
        if !isProbingValues, api.owner == "View", api.name == "lineLimit" {
            try requireLiteralLineLimits(api, arguments: arguments, receiverCount: receiver == nil ? 0 : 1, at: at)
        }
        let finished = isProbingValues ? arguments : try checkedSliderStep(api, arguments: arguments, receiverCount: receiver == nil ? 0 : 1, at: at)
        return Expr(.view(api: api.id, arguments: finished), type: .view, position: at)
    }

    private func requireLiteralLineLimits(_ api: ViewAPI, arguments: [Expr?], receiverCount: Int, at: Int32) throws {
        let reserves = api.parameters.contains { $0.label == "reservesSpace" }
        let alternative = "write the limits as integer literals from 1 to \(swiftUIMaximumLineLimit), as in lineLimit(2...4)"
        func literalLimit(_ value: Expr) throws -> Int {
            guard let number = literalNumber(value), number == number.rounded(), number >= 1, number <= Double(swiftUIMaximumLineLimit) else {
                throw failure(.unsupportedMember, at: value.position, item: "line limit that is not an integer literal from 1 to \(swiftUIMaximumLineLimit)", alternative: alternative)
            }
            return Int(number)
        }
        for (index, parameter) in api.parameters.enumerated() {
            guard let value = arguments[index + receiverCount] else { continue }
            if parameter.kind == .intRange {
                guard case .view(_, let bounds) = value.kind, bounds.count == 2, let lower = bounds[0], let upper = bounds[1] else {
                    throw failure(.unsupportedMember, at: value.position, item: "line limit range that is not written as a literal range", alternative: alternative)
                }
                let low = try literalLimit(lower)
                let high = try literalLimit(upper)
                if low > high {
                    throw failure(.wrongArguments, at: value.position, item: "line limit range \(low)...\(high) whose lower bound is above its upper bound", alternative: alternative)
                }
            } else if parameter.kind == .int, reserves {
                _ = try literalLimit(value)
            }
        }
    }

    private func requireAdaptiveMinimum(_ api: ViewAPI, arguments: [Expr?], at: Int32) throws {
        guard let index = api.parameters.firstIndex(where: { $0.label == "minimum" }), index < arguments.count, let value = arguments[index],
              let minimum = literalNumber(value) else { return }
        guard minimum >= smallestAdaptiveGridMinimum else {
            throw failure(
                .wrongArguments,
                at: value.position,
                item: "GridItem.Size.adaptive with minimum \(minimum)",
                alternative: "write a minimum of at least \(Int(smallestAdaptiveGridMinimum)), as in .adaptive(minimum: 80)"
            )
        }
    }

    private func rejectSpacingThatCancelsAnAdaptiveMinimum(_ api: ViewAPI, arguments: [Expr?], at: Int32) throws {
        guard let sizeIndex = api.parameters.firstIndex(where: { $0.label == nil && $0.valueType == "GridItem.Size" }),
              let spacingIndex = api.parameters.firstIndex(where: { $0.label == "spacing" }),
              sizeIndex < arguments.count, spacingIndex < arguments.count,
              let size = arguments[sizeIndex], let spacingValue = arguments[spacingIndex], let spacing = literalNumber(spacingValue),
              case .view(let sizeAPI, let sizeArguments) = size.kind,
              importedAPIs("GridItem.Size.adaptive").contains(where: { $0.id == sizeAPI }),
              let minimumValue = sizeArguments.first ?? nil, let minimum = literalNumber(minimumValue),
              minimum + spacing <= 0 else { return }
        throw failure(
            .wrongArguments,
            at: spacingValue.position,
            item: "GridItem spacing \(spacing) that cancels its adaptive minimum \(minimum)",
            alternative: "keep the spacing above minus the minimum, as in GridItem(.adaptive(minimum: 80), spacing: 8)"
        )
    }

    private func requireOrderedLiterals(_ api: ViewAPI, arguments: [Expr?], receiverCount: Int, ordered: OrderedNumberParameters, at: Int32) throws {
        guard let upperIndex = api.parameters.firstIndex(where: { $0.label == ordered.upper }),
              let lowerIndex = api.parameters.firstIndex(where: { $0.label == ordered.lower }) else {
            return
        }
        let name = "\(api.owner).\(api.name)"
        let alternative = "write \(ordered.lower): and \(ordered.upper): as number literals with \(ordered.lower) at most \(ordered.upper)"
        func literal(_ index: Int) throws -> Double? {
            guard let value = arguments[index + receiverCount] else { return nil }
            guard let number = literalNumber(value) else {
                throw failure(.unsupportedSyntax, at: value.position, item: "computed \(api.parameters[index].label ?? "value") of \(name)", alternative: alternative)
            }
            return number
        }
        let upper = try literal(upperIndex)
        let lower = try literal(lowerIndex) ?? ordered.lowerDefault
        if let upper, let lower, !(lower <= upper) {
            throw failure(.wrongArguments, at: at, item: "\(name) with \(ordered.lower) \(lower) above \(ordered.upper) \(upper)", alternative: alternative)
        }
    }

    private func rejectTextSectorAngles(_ api: ViewAPI, labeled: some Sequence<(String?, Expr?)>, at: Int32) throws {
        guard api.owner == "SectorMark" else { return }
        for (label, value) in labeled where label == "angle" {
            guard let value, plottedType(value) == .string else { continue }
            throw failure(.unsupportedType, at: at, item: "SectorMark with String angles", alternative: "plot an Int or Double angle, as in SectorMark(angle: .value(\"Total\", total))")
        }
    }

    private func unifyPlotted(_ members: [(label: String?, value: Expr)], group: String, at: Int32) throws {
        let types = members.compactMap { plottedType($0.value) }
        guard let first = types.first, types.contains(where: { $0 != first }) else { return }
        let promotable = members.allSatisfy { member in
            plottedType(member.value) == .double || plottedLiteral(member.value) != nil
        }
        if let computed = members.first(where: { plottedType($0.value) == .int && isLiteralArithmetic($0.value) && plottedLiteral($0.value) == nil }),
           members.contains(where: { plottedType($0.value) == .double }) {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "\(computed.label ?? "value") computed from integer literals beside a Double",
                alternative: "write it as a Double literal"
            )
        }
        if promotable {
            for member in members {
                promotePlottedLiteral(member.value)
            }
            return
        }
        let mismatched = members.first { plottedType($0.value) != first }?.label ?? "value"
        throw failure(
            .typeMismatch,
            at: at,
            item: "\(mismatched) must have the same type as the other \(group) values",
            alternative: "plot \(solver.describe(first)) values"
        )
    }

    private func rejectDatesOutsidePositions(_ api: ViewAPI, parameters: some Sequence<(ViewAPIParameter, Expr?)>) throws {
        for (parameter, value) in parameters where !parameter.acceptsDates {
            guard let value, let plotted = plottedValue(value), solver.shallow(plotted.type) == .date else { continue }
            throw failure(
                .unsupportedType,
                at: plotted.position,
                item: "Date plotted as \(parameter.label ?? "the value") of \(api.owner == "ChartContent" ? api.name : api.owner)",
                alternative: "plot a Date only as a mark's x, y, xStart, xEnd, yStart or yEnd"
            )
        }
    }

    private func plottedValue(_ value: Expr) -> Expr? {
        guard case .view(let api, let parts) = value.kind, api == plottableAPI || api == datePlottableAPI, parts.count >= 3 else { return nil }
        return parts[2]
    }

    private func isLiteralArithmetic(_ value: Expr) -> Bool {
        guard let plotted = plottedValue(value) else { return false }
        return isBuiltFromLiterals(plotted)
    }

    private func isBuiltFromLiterals(_ value: Expr) -> Bool {
        switch value.kind {
        case .integerLiteral, .floatLiteral: true
        case .negate(let operand): isBuiltFromLiterals(operand)
        case .arithmetic(.remainder, _, _): false
        case .arithmetic(_, let left, let right): isBuiltFromLiterals(left) && isBuiltFromLiterals(right)
        default: false
        }
    }

    private func plottedLiteral(_ value: Expr) -> Expr? {
        guard let plotted = plottedValue(value) else { return nil }
        if case .integerLiteral = plotted.kind { return plotted }
        if case .negate(let operand) = plotted.kind, case .integerLiteral = operand.kind { return plotted }
        return nil
    }

    private func promotePlottedLiteral(_ value: Expr) {
        guard let plotted = plottedLiteral(value), let number = literalNumber(plotted) else { return }
        plotted.kind = .floatLiteral(number)
        plotted.type = .double
    }

    private func plottedType(_ value: Expr) -> TypeRef? {
        plottedValue(value).map { solver.shallow($0.type) }
    }

    func plottableArgument(label: ExprSyntax, value: ExprSyntax, unit: ExprSyntax?, calendar: ExprSyntax?, at: Int32) throws -> Expr {
        if case .named(textValueType)? = valueRoot(of: label), label.is(FunctionCallExprSyntax.self) {
            throw failure(.unsupportedSyntax, at: position(of: label), item: "Text as a chart label", alternative: "use a string literal or a String variable")
        }
        let labelAt = position(of: label)
        let labelKind: Int
        let labelValue: Expr
        if let literal = label.as(StringLiteralExprSyntax.self) {
            if literal.segments.contains(where: { $0.is(ExpressionSegmentSyntax.self) }) {
                throw failure(.unsupportedSyntax, at: labelAt, item: "interpolated chart label", alternative: "use a string literal or a String variable")
            }
            labelKind = 0
            labelValue = try expression(label, expected: .string)
        } else {
            guard isPlainStringValue(label) else {
                throw failure(.unsupportedSyntax, at: labelAt, item: "chart label \(text(of: label))", alternative: "use a string literal or a String variable")
            }
            labelKind = 1
            labelValue = try coerce(try expression(label, expected: .string), to: .string, syntax: label)
        }
        let firstVariable = solver.variableCount
        let plotted = try expression(value)
        if solver.isLiteralVariable(plotted.type) {
            solver.applyLiteralDefaults(from: firstVariable)
        }
        if let calendar {
            throw failure(.unsupportedSyntax, at: position(of: calendar), item: "calendar: of a chart date value", alternative: "leave out calendar:, so Charts bins by the current calendar")
        }
        switch solver.shallow(plotted.type) {
        case .date:
            let unitIndex = try unit.map(chartDateUnitIndex) ?? -1
            let unitValue = Expr(.integerLiteral(unitIndex, Double(unitIndex)), type: .int, position: at)
            let kind = Expr(.integerLiteral(labelKind, Double(labelKind)), type: .int, position: labelAt)
            return Expr(.view(api: datePlottableAPI, arguments: [kind, labelValue, plotted, unitValue]), type: .view, position: at)
        case .int, .double, .string:
            guard unit == nil else {
                throw failure(
                    .typeMismatch,
                    at: position(of: value),
                    item: "unit: with a chart value of type \(solver.describe(plotted.type))",
                    alternative: "pass unit: only with a Date, as in .value(\"Day\", item.date, unit: .day)"
                )
            }
        default:
            if solver.isPoisoned(plotted.type) { throw ResolveAbort() }
            throw failure(
                .unsupportedType,
                at: position(of: value),
                item: "chart value of type \(solver.describe(plotted.type))",
                alternative: "plot an Int, Double, String or Date"
            )
        }
        if let number = literalNumber(plotted), !(abs(number) <= maximumViewNumber) {
            throw failure(.wrongArguments, at: position(of: value), item: "view number \(text(of: value)) is beyond the limit of 1e9")
        }
        let kind = Expr(.integerLiteral(labelKind, Double(labelKind)), type: .int, position: labelAt)
        return Expr(.view(api: plottableAPI, arguments: [kind, labelValue, plotted]), type: .view, position: at)
    }

    func chartContentExpression(_ syntax: ExprSyntax) throws -> Expr {
        viewDepth += 1
        defer { viewDepth -= 1 }
        let at = position(of: syntax)
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self) else {
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax)) in a Chart")
        }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self) {
            let name = member.declName.baseName.text
            guard member.declName.argumentNames == nil, let baseSyntax = member.base else {
                throw failure(.unsupportedSyntax, at: at, item: "chart modifier \(text(of: member))")
            }
            let base = try chartContentExpression(baseSyntax)
            if name == "lineStyle", call.arguments.count == 1, call.arguments.first?.label == nil, call.trailingClosure == nil,
               let argument = call.arguments.first {
                let style = try strokeStyleNode(argument.expression)
                return Expr(.view(api: chartLineStyleViewAPI, arguments: [base, style]), type: .view, position: at)
            }
            let candidates = importedAPIs("ChartContent.\(name)")
            guard !candidates.isEmpty else {
                throw failure(.unsupportedMember, at: at, item: "chart modifier \(name)")
            }
            let values = try viewArguments(call, candidates: candidates)
            let api = try select(candidates, values, item: "\(name) arguments", at: at)
            return try view(api, receiver: base, values, at: at)
        }
        guard let callee = call.calledExpression.as(DeclReferenceExprSyntax.self), callee.argumentNames == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax)) in a Chart")
        }
        let name = callee.baseName.text
        if lookup(name) != nil || visibleGlobalFunctions(name) != nil || structNamed(name) != nil || enumNamed(name) != nil {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) used as chart content", alternative: "use a mark such as BarMark")
        }
        if name == "ForEach" {
            return try forEachView(call, at: at)
        }
        let candidates = importedAPIs("\(name).init").filter(\.isChartContent)
        guard !candidates.isEmpty else {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) inside a Chart", alternative: "use a mark such as BarMark")
        }
        let values = try viewArguments(call, candidates: candidates)
        let api = try select(candidates, values, item: "\(name) arguments", at: at)
        return try view(api, receiver: nil, values, at: at)
    }
}

let maximumViewDepth = 128

private let plottableAPI = -6

private let colorViewAPI = -9

private let staticShapeNames = Set(swiftUIEntries.filter { $0.isStaticMember && swiftUIShapeTypes[$0.owner] != nil }.map(\.name))

let childViewTypePrefix = "struct:"

private let pendingViewAlternatives: [String: String] = [
    "MultiDatePicker": dateAlternative,
    "ShareLink": "sharing reaches other apps, which needs a host capability; show the text to copy instead",
    "PhotosPicker": photoAlternative,
    "Path": "draw with built-in shapes such as Rectangle(), Capsule() or RoundedRectangle(cornerRadius:)",
    "PhaseAnimator": "animate a state change with withAnimation or animation(_:value:)",
    "KeyframeAnimator": "animate a state change with withAnimation or animation(_:value:)",
]

private let navigationViewAlternatives: [String: String] = [
    "NavigationView": "NavigationView is deprecated; use NavigationStack",
]

private let unavailableOnMacOSModifiers: [String: String] = [
    "navigationBarTitleDisplayMode": "remove it; macOS has no inline or large titles",
    "navigationBarItems": "use .toolbar { ToolbarItem(placement: .primaryAction) { ... } }",
    "navigationBarHidden": "remove it",
    "navigationBarBackButtonHidden": "remove it",
    "navigationBarTitle": "use .navigationTitle",
]

private let deprecatedOnIOSModifiers: [String: String] = [
    "navigationBarItems": "use .toolbar { ToolbarItem(placement: .topBarTrailing) { ... } }",
    "navigationBarHidden": "leave it out; a navigation stack keeps its bar",
    "navigationBarTitle": "use .navigationTitle",
]

private let gestureAlternative = "the engine supports onTapGesture and onLongPressGesture, and a Slider for dragging a value"

let dateAlternative = "use a DatePicker for one date, and keep several in a Set<Date> chosen through buttons"
let fileAlternative = "programs have no file access; reading or writing files needs a host capability"
let photoAlternative = "programs have no photo library access; choosing photos needs a host capability"


let pendingNameAlternatives: [String: String] = [
    "StrokeStyle": "write StrokeStyle(lineWidth:lineCap:lineJoin:miterLimit:dash:dashPhase:) directly in stroke(style:) or stroke(_:style:)",
    "CGLineCap": "write .butt, .round or .square directly in StrokeStyle(lineCap:)",
    "CGLineJoin": "write .miter, .round or .bevel directly in StrokeStyle(lineJoin:)",
    "UIScreen": "programs cannot read the screen; let SwiftUI size views with frame(maxWidth: .infinity), Spacer and stacks",
    "UIDevice": "programs cannot read the device; design one layout that adapts with stacks and ViewThatFits",
    "UIApplication": "programs cannot reach the host app; open links and change settings through a host capability",
    "UIColor": "use Color(.systemBackground) or another system color by name, or a SwiftUI color such as Color.secondary",
    "UIFont": "use Font, such as .font(.title2) or .font(.system(size: 17))",
    "UIImage": "use Image(systemName:) or Image(\"name\")",
    "Timer": timerFormAlternative,
    "Just": publisherAlternative,
    "PassthroughSubject": publisherAlternative,
    "CurrentValueSubject": publisherAlternative,
    "AnyPublisher": publisherAlternative,
    "Publishers": publisherAlternative,
    "AnyCancellable": timerFormAlternative,
    "Cancellable": timerFormAlternative,
    "DispatchQueue": concurrencyAlternative,
    "AsyncStream": concurrencyAlternative,
    "AsyncThrowingStream": concurrencyAlternative,
    "TaskGroup": concurrencyAlternative,
    "ThrowingTaskGroup": concurrencyAlternative,
    "JSONSerialization": encodingAlternative,
    "PropertyListDecoder": jsonAlternative,
    "PropertyListEncoder": encodingAlternative,
    "FileManager": fileAlternative,
    "Bundle": "programs cannot read the host app's bundle; put the data in the program as a literal",
    "UserDefaults": "programs cannot keep data in the host's defaults; keep it in @State",
    "NSURL": "use URL(string:)",
    "WKWebView": "programs cannot show web pages; fetch the data with URLSession and show it with SwiftUI views",
    "NavigationPath": "the engine has no NavigationPath; bind NavigationStack(path:) to an array of one Hashable type, such as an enum with a case for each screen: @State private var path: [Route] = [], path.append(.detail(item)), and .navigationDestination(for: Route.self) { route in ... }",
    "NotificationCenter": "the engine reaches the system only through host capabilities, and has no notifications",
    "ObjectIdentifier": "compare objects with ===, or give the class an id property",
    "Mirror": "read the properties by name",
]

private let pendingModifierAlternatives: [String: String] = [
    "sensoryFeedback": "leave it out; the engine plays no haptics yet",
    "gesture": gestureAlternative,
    "simultaneousGesture": gestureAlternative,
    "highPriorityGesture": gestureAlternative,
    "matchedGeometryEffect": "animate frame, offset or opacity with withAnimation, or use a transition",
    "phaseAnimator": "animate a state change with withAnimation or animation(_:value:)",
    "keyframeAnimator": "animate a state change with withAnimation or animation(_:value:)",
    "symbolEffect": "animate the image with scaleEffect or opacity and animation(_:value:)",
    "fileImporter": fileAlternative,
    "fileExporter": fileAlternative,
    "fileMover": fileAlternative,
    "photosPicker": photoAlternative,
    "inspector": "the engine has no inspector column; show the details in a sheet, or beside the content in an HStack",
]

private let concreteTypesWithOwnMethods: Set<String> = ["Text", "Image"]

let keyboardTypeAPI = -45
let textContentTypeAPI = -46

let keyboardTypeNames = [
    "default", "asciiCapable", "numbersAndPunctuation", "URL", "numberPad", "phonePad", "namePhonePad",
    "emailAddress", "decimalPad", "twitter", "webSearch", "asciiCapableNumberPad",
]

let textContentTypeNames = [
    "name", "namePrefix", "givenName", "middleName", "familyName", "nameSuffix", "nickname", "jobTitle",
    "organizationName", "location", "fullStreetAddress", "streetAddressLine1", "streetAddressLine2",
    "addressCity", "addressState", "addressCityAndState", "sublocality", "countryName", "postalCode",
    "telephoneNumber", "emailAddress", "URL",
]

private let secretContentTypes: Set<String> = [
    "username", "password", "newPassword", "oneTimeCode", "creditCardNumber", "creditCardSecurityCode", "creditCardExpiration",
    "creditCardExpirationMonth", "creditCardExpirationYear", "creditCardName", "creditCardGivenName",
    "creditCardMiddleName", "creditCardFamilyName", "creditCardType", "cellularEID", "cellularIMEI",
]

extension Resolver {
    func textInputModifier(receiver: Expr, call: FunctionCallExprSyntax, name: String, at: Int32) throws -> Expr {
        let alternative = name == "keyboardType" ? "write .keyboardType(.numberPad)" : "write .textContentType(.emailAddress)"
        guard platform == .iOS else {
            if let leftOut = leftOutOnMacOS("view modifier \(name)", key: name, at: at) { throw leftOut }
            throw unavailableOnPlatform("view modifier \(name)", alternative: "leave it out; macOS has no on-screen keyboard", at: at)
        }
        guard call.arguments.count == 1, call.trailingClosure == nil, let argument = call.arguments.first, argument.label == nil,
              let member = argument.expression.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "arguments of \(name)", alternative: alternative)
        }
        let value = member.declName.baseName.text
        let expectedBase = name == "keyboardType" ? "UIKeyboardType" : "UITextContentType"
        if let base = member.base, text(of: base) != expectedBase {
            throw failure(.unsupportedSyntax, at: position(of: argument.expression), item: "\(name) \(text(of: argument.expression))", alternative: alternative)
        }
        if name == "textContentType", secretContentTypes.contains(value) {
            throw failure(
                .unsupportedMember,
                at: position(of: argument.expression),
                item: "textContentType(.\(value)), which marks a secret",
                alternative: "programs never handle passwords, codes or card numbers; the host owns secrets"
            )
        }
        let names = name == "keyboardType" ? keyboardTypeNames : textContentTypeNames
        guard let index = names.firstIndex(of: value) else {
            throw failure(.unsupportedMember, at: position(of: argument.expression), item: "\(name)(.\(value))", alternative: "use one of \(names.map { ".\($0)" }.joined(separator: ", "))")
        }
        let api = name == "keyboardType" ? keyboardTypeAPI : textContentTypeAPI
        return Expr(.view(api: api, arguments: [receiver, Expr(.integerLiteral(index, Double(index)), type: .int, position: at)]), type: .view, position: at)
    }
}

let toolbarBackgroundAPI = -49
let textSelectionAPI = -50
private let textSelectabilityNames = ["disabled", "enabled"]
let toolbarVisibilityNames = ["automatic", "visible", "hidden"]
private let toolbarBackgroundAlternative = "write .toolbarBackground(.hidden, for: .navigationBar), or .visible or .automatic"

extension Resolver {
    func toolbarBackgroundModifier(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let arguments = Array(call.arguments)
        guard call.trailingClosure == nil, arguments.count == 2, arguments[0].label == nil, arguments[1].label?.text == "for",
              let visibility = arguments[0].expression.as(MemberAccessExprSyntax.self), visibility.declName.argumentNames == nil,
              visibility.base == nil || visibility.base.map({ text(of: $0) }) == "Visibility",
              let index = toolbarVisibilityNames.firstIndex(of: visibility.declName.baseName.text) else {
            throw failure(.unsupportedSyntax, at: at, item: "arguments of toolbarBackground", alternative: toolbarBackgroundAlternative)
        }
        guard let bar = arguments[1].expression.as(MemberAccessExprSyntax.self), bar.declName.argumentNames == nil,
              bar.base == nil || bar.base.map({ text(of: $0) }) == "ToolbarPlacement",
              bar.declName.baseName.text == "navigationBar" else {
            throw failure(
                .unsupportedMember,
                at: position(of: arguments[1].expression),
                item: "toolbarBackground for \(text(of: arguments[1].expression))",
                alternative: "the engine changes only the navigation bar of a stack the program draws; write for: .navigationBar"
            )
        }
        return Expr(.view(api: toolbarBackgroundAPI, arguments: [receiver, Expr(.integerLiteral(index, Double(index)), type: .int, position: at)]), type: .view, position: at)
    }
}

extension Resolver {
    func textSelectionModifier(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        guard call.trailingClosure == nil, call.arguments.count == 1, let argument = call.arguments.first, argument.label == nil,
              let member = argument.expression.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.argumentNames == nil,
              let index = textSelectabilityNames.firstIndex(of: member.declName.baseName.text) else {
            throw failure(.unsupportedSyntax, at: at, item: "arguments of textSelection", alternative: "write .textSelection(.enabled) or .textSelection(.disabled)")
        }
        return Expr(.view(api: textSelectionAPI, arguments: [receiver, Expr(.integerLiteral(index, Double(index)), type: .int, position: at)]), type: .view, position: at)
    }
}
