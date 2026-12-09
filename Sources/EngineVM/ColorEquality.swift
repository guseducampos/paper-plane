import EngineBytecode

private let maximumColorComparisonDepth = 64

enum ColorComparison {
    case equal
    case different
    case uncertain
}

extension Machine {
    func performColorOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        guard operation == .colorsEqual else { return nil }
        switch compareColors(registers.refs[0], registers.refs[1]) {
        case .equal:
            registers.resultRaw[0] = 1
        case .different:
            registers.resultRaw[0] = 0
        case .uncertain:
            return .colorsBuiltDifferently
        }
        return nil
    }

    private func compareColors(_ left: Ref, _ right: Ref) -> ColorComparison {
        if sameValue(left, right, depth: 0) { return .equal }
        let leftNamed = isNamedColor(left)
        let rightNamed = isNamedColor(right)
        if leftNamed && rightNamed { return .different }
        if hasExactComponents(left) || hasExactComponents(right) { return .uncertain }
        return leftNamed || rightNamed ? .different : .uncertain
    }

    private func hasExactComponents(_ reference: Ref) -> Bool {
        guard isNamedColor(reference) else { return false }
        let index = Int(storagePointer(reference).pointee.function)
        return program.viewLayouts[index].arguments.count > 1
    }

    private func isNamedColor(_ reference: Ref) -> Bool {
        guard reference != nil else { return false }
        let storage = storagePointer(reference)
        let index = Int(storage.pointee.function)
        return program.viewLayouts.indices.contains(index) && program.viewLayouts[index].api == staticValueViewAPI
    }

    private func sameValue(_ left: Ref, _ right: Ref, depth: Int) -> Bool {
        guard depth < maximumColorComparisonDepth else { return false }
        guard let left, let right else { return left == nil && right == nil }
        if left == right { return true }
        let leftStorage = storagePointer(left)
        let rightStorage = storagePointer(right)
        let leftIndex = Int(leftStorage.pointee.function)
        let rightIndex = Int(rightStorage.pointee.function)
        guard leftIndex >= 0, leftIndex < viewLayoutCount, rightIndex >= 0, rightIndex < viewLayoutCount else { return false }
        let layout = program.viewLayouts[leftIndex]
        let other = program.viewLayouts[rightIndex]
        guard Int(leftStorage.pointee.rawCount) == layout.rawCount, Int(leftStorage.pointee.refCount) == layout.refCount,
              Int(rightStorage.pointee.rawCount) == other.rawCount, Int(rightStorage.pointee.refCount) == other.refCount else { return false }
        guard layout.api == other.api, layout.arguments == other.arguments else { return false }
        let leftRaw = leftStorage.rawSlots
        let rightRaw = rightStorage.rawSlots
        let leftRefs = leftStorage.refSlots
        let rightRefs = rightStorage.refSlots
        var nextRaw = 0
        var nextRef = 0
        for kind in layout.arguments {
            guard let kind else { continue }
            switch kind {
            case .double, .int, .bool, .date:
                guard leftRaw[nextRaw] == rightRaw[nextRaw] else { return false }
                nextRaw += 1
            case .string:
                guard stringValue(leftRefs[nextRef]) == stringValue(rightRefs[nextRef]) else { return false }
                nextRef += 1
            case .view:
                guard sameValue(leftRefs[nextRef], rightRefs[nextRef], depth: depth + 1) else { return false }
                nextRef += 1
            case .views:
                guard sameViews(leftRefs[nextRef], rightRefs[nextRef], depth: depth + 1) else { return false }
                nextRef += 1
            default:
                return false
            }
        }
        return true
    }

    private func sameViews(_ left: Ref, _ right: Ref, depth: Int) -> Bool {
        guard let left, let right else { return left == nil && right == nil }
        let leftArray = arrayPointer(left)
        let rightArray = arrayPointer(right)
        guard leftArray.pointee.count == rightArray.pointee.count else { return false }
        for element in 0..<leftArray.pointee.count {
            guard sameValue(leftArray.pointee.refs?[element], rightArray.pointee.refs?[element], depth: depth) else { return false }
        }
        return true
    }
}
