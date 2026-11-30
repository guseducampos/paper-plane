import EngineBytecode

enum CapturedLeaf {
    case word(Int)
    case real(Int)
    case text(Ref)
    case object(Ref)
    case collection(Ref, element: CapturedShape, stride: DescribedStride, unordered: Bool)

    var isCollection: Bool {
        if case .collection = self { return true }
        return false
    }

    var reference: Ref {
        switch self {
        case .word, .real: nil
        case .text(let reference), .object(let reference), .collection(let reference, _, _, _): reference
        }
    }
}

struct CaptureSnapshot {
    var leaves: [CapturedLeaf]
    var isTruncated: Bool

    static var empty: CaptureSnapshot { CaptureSnapshot(leaves: [], isTruncated: false) }
}

private let unreadableBoxMark = Int.min

private struct CapturedValues {
    let raw: UnsafeMutablePointer<Int>?
    let refs: UnsafeMutablePointer<Ref>?
    let rawCount: Int
    let refCount: Int

    func offset(by stride: DescribedStride) -> CapturedValues? {
        guard stride.raw >= 0, stride.ref >= 0, stride.raw <= rawCount, stride.ref <= refCount else { return nil }
        return CapturedValues(raw: raw.map { $0 + stride.raw }, refs: refs.map { $0 + stride.ref }, rawCount: rawCount - stride.raw, refCount: refCount - stride.ref)
    }

    func word(_ index: Int) -> Int? {
        guard index >= 0, index < rawCount, let raw else { return nil }
        return raw[index]
    }

    func reference(_ index: Int) -> Ref? {
        guard index >= 0, index < refCount, let refs else { return nil }
        return refs[index]
    }
}

struct CaptureBudget {
    var remaining = maximumComparedCaptureValues
    var textBytes = maximumComparedCaptureTextBytes
    var depth = 0

    var isSpent: Bool { remaining <= 0 }

    mutating func spend(_ count: Int = 1) {
        remaining -= count
    }

    mutating func spendText(_ count: Int) {
        textBytes -= count
        if textBytes < 0 {
            remaining = 0
        }
    }

    mutating func enter() -> Bool {
        guard depth < maximumComparedCaptureDepth else {
            remaining = 0
            return false
        }
        depth += 1
        return true
    }

    mutating func leave() {
        depth -= 1
    }
}

extension Machine {
    func captureSnapshot(of builder: Ref, comparison index: Int) -> CaptureSnapshot {
        guard index >= 0, index < program.lazyRowCaptureComparisons.count, let builder, builder.pointee.kind == .storage else { return .empty }
        let parts = program.lazyRowCaptureComparisons[index].parts
        guard !parts.isEmpty else { return .empty }
        let storage = storagePointer(builder)
        let values = CapturedValues(raw: storage.pointee.raw, refs: storage.pointee.refs, rawCount: Int(storage.pointee.rawCount), refCount: Int(storage.pointee.refCount))
        var leaves: [CapturedLeaf] = []
        var budget = CaptureBudget()
        for part in parts {
            guard let value = values.offset(by: part.offset) else { continue }
            collectLeaves(part.shape, value, into: &leaves, budget: &budget)
        }
        for leaf in leaves {
            retain(leaf.reference)
        }
        return CaptureSnapshot(leaves: leaves, isTruncated: budget.isSpent)
    }

    func releaseCaptureSnapshot(_ snapshot: CaptureSnapshot) {
        for leaf in snapshot.leaves {
            heap.release(leaf.reference)
        }
    }

    func captureSnapshotsAreEqual(_ before: CaptureSnapshot, _ after: CaptureSnapshot) -> Bool {
        guard before.isTruncated || after.isTruncated || before.leaves.count == after.leaves.count else { return false }
        let old = before.leaves
        let new = after.leaves
        var budget = CaptureBudget()
        for (before, after) in zip(old, new) where !before.isCollection || !after.isCollection {
            guard leafIsEqual(before, after, budget: &budget) else { return false }
        }
        if budget.isSpent { return true }
        for (before, after) in zip(old, new) where before.isCollection && after.isCollection {
            guard leafIsEqual(before, after, budget: &budget) else { return budget.isSpent }
            if budget.isSpent { return true }
        }
        return true
    }

    private func collectLeaves(_ shape: CapturedShape, _ values: CapturedValues, into leaves: inout [CapturedLeaf], budget: inout CaptureBudget) {
        guard !budget.isSpent, budget.enter() else { return }
        defer { budget.leave() }
        budget.spend()
        switch shape {
        case .word:
            leaves.append(.word(values.word(0) ?? 0))
        case .real:
            leaves.append(.real(values.word(0) ?? 0))
        case .text:
            leaves.append(.text(values.reference(0) ?? nil))
        case .object:
            leaves.append(.object(values.reference(0) ?? nil))
        case .array(let element, let stride):
            leaves.append(.collection(values.reference(0) ?? nil, element: element, stride: stride, unordered: false))
        case .unordered(let element, let stride):
            leaves.append(.collection(values.reference(0) ?? nil, element: element, stride: stride, unordered: true))
        case .arrayOfLiveValues(let element, let stride):
            collectElements(of: values.reference(0) ?? nil, element: element, stride: stride, into: &leaves, budget: &budget)
        case .optional(let wrapped):
            let tag = values.word(0) ?? 0
            leaves.append(.word(tag))
            guard tag != 0, let payload = values.offset(by: DescribedStride(raw: 1, ref: 0)) else { return }
            collectLeaves(wrapped, payload, into: &leaves, budget: &budget)
        case .structure(let parts):
            for part in parts {
                guard let field = values.offset(by: part.offset) else { continue }
                collectLeaves(part.shape, field, into: &leaves, budget: &budget)
            }
        case .enumeration(let cases):
            let tag = values.word(0) ?? 0
            leaves.append(.word(tag))
            guard tag >= 0, tag < cases.count else { return }
            for part in cases[tag] {
                guard let field = values.offset(by: part.offset) else { continue }
                collectLeaves(part.shape, field, into: &leaves, budget: &budget)
            }
        case .box(let inner, let stride):
            guard let contents = boxContents(values.reference(0) ?? nil, stride: stride) else {
                leaves.append(.word(unreadableBoxMark))
                return
            }
            collectLeaves(inner, contents, into: &leaves, budget: &budget)
        case .closure:
            let closure = values.reference(0) ?? nil
            guard let (function, captures) = closureCaptures(closure) else {
                leaves.append(.object(closure))
                return
            }
            leaves.append(.word(function))
            for part in program.closureCaptureComparisons[function]?.parts ?? [] {
                guard let field = captures.offset(by: part.offset) else { continue }
                collectLeaves(part.shape, field, into: &leaves, budget: &budget)
            }
        case .unknown:
            return
        }
    }

    private func collectElements(of array: Ref, element: CapturedShape, stride: DescribedStride, into leaves: inout [CapturedLeaf], budget: inout CaptureBudget) {
        guard let array, array.pointee.kind == .array else {
            leaves.append(.object(array))
            return
        }
        let elements = arrayPointer(array)
        guard Int(elements.pointee.rawStride) == stride.raw, Int(elements.pointee.refStride) == stride.ref else {
            leaves.append(.object(array))
            return
        }
        leaves.append(.word(elements.pointee.count))
        for index in 0..<elements.pointee.count {
            guard !budget.isSpent else { return }
            collectLeaves(element, arrayElement(elements, at: index, stride: stride), into: &leaves, budget: &budget)
        }
    }

    private func closureCaptures(_ closure: Ref) -> (Int, CapturedValues)? {
        guard let closure, closure.pointee.kind == .storage else { return nil }
        let storage = storagePointer(closure)
        let function = Int(storage.pointee.function)
        guard function >= 0 else { return nil }
        return (function, CapturedValues(raw: storage.pointee.raw, refs: storage.pointee.refs, rawCount: Int(storage.pointee.rawCount), refCount: Int(storage.pointee.refCount)))
    }

    private func boxContents(_ box: Ref, stride: DescribedStride) -> CapturedValues? {
        guard let box, box.pointee.kind == .storage else { return nil }
        let function = storagePointer(box).pointee.function
        guard function == boxStorageFunction || function == projectionStorageFunction || function == constantStorageFunction,
              let target = bindingTarget(box), case .found(let leaf) = locateLeaf(target, unique: false),
              leaf.fits(raw: stride.raw, refs: stride.ref) else { return nil }
        return CapturedValues(raw: leaf.raw, refs: leaf.refs, rawCount: leaf.rawCount, refCount: leaf.refCount)
    }

    private func leafIsEqual(_ old: CapturedLeaf, _ new: CapturedLeaf, budget: inout CaptureBudget) -> Bool {
        switch (old, new) {
        case (.word(let before), .word(let after)):
            return before == after
        case (.real(let before), .real(let after)):
            return Double(bitPattern: UInt64(bitPattern: Int64(before))) == Double(bitPattern: UInt64(bitPattern: Int64(after)))
        case (.text(let before), .text(let after)):
            return textsAreEqual(before, after, budget: &budget)
        case (.object(let before), .object(let after)):
            return before == after
        case (.collection(let before, let element, let stride, let unordered), .collection(let after, _, _, _)):
            return collectionsAreEqual(before, after, element: element, stride: stride, unordered: unordered, budget: &budget)
        default:
            return false
        }
    }

    private func textsAreEqual(_ before: Ref, _ after: Ref, budget: inout CaptureBudget) -> Bool {
        if before == after { return true }
        guard let before, let after, before.pointee.kind == .string, after.pointee.kind == .string else { return false }
        let old = stringValue(before)
        let new = stringValue(after)
        budget.spendText(min(old.utf8.count, new.utf8.count))
        guard !budget.isSpent else { return true }
        return old == new
    }

    private func collectionsAreEqual(_ before: Ref, _ after: Ref, element: CapturedShape, stride: DescribedStride, unordered: Bool, budget: inout CaptureBudget) -> Bool {
        if before == after { return true }
        guard let before, let after, before.pointee.kind == .array, after.pointee.kind == .array else { return false }
        let old = arrayPointer(before)
        let new = arrayPointer(after)
        let count = old.pointee.count
        guard count == new.pointee.count else { return false }
        guard Int(old.pointee.rawStride) == stride.raw, Int(old.pointee.refStride) == stride.ref,
              Int(new.pointee.rawStride) == stride.raw, Int(new.pointee.refStride) == stride.ref else { return false }
        let oldElement = { (index: Int) in self.arrayElement(old, at: index, stride: stride) }
        let newElement = { (index: Int) in self.arrayElement(new, at: index, stride: stride) }
        guard unordered else {
            for index in 0..<count {
                guard valuesAreEqual(element, oldElement(index), newElement(index), budget: &budget) else { return budget.isSpent }
                if budget.isSpent { return true }
            }
            return true
        }
        for index in 0..<count {
            var found = false
            for candidate in 0..<count where valuesAreEqual(element, newElement(index), oldElement(candidate), budget: &budget) {
                found = true
                break
            }
            if budget.isSpent { return true }
            guard found else { return false }
        }
        return true
    }

    private func arrayElement(_ array: UnsafeMutablePointer<ArrayObject>, at index: Int, stride: DescribedStride) -> CapturedValues {
        CapturedValues(
            raw: array.pointee.raw.map { $0 + index * stride.raw },
            refs: array.pointee.refs.map { $0 + index * stride.ref },
            rawCount: stride.raw,
            refCount: stride.ref
        )
    }

    private func valuesAreEqual(_ shape: CapturedShape, _ before: CapturedValues, _ after: CapturedValues, budget: inout CaptureBudget) -> Bool {
        guard !budget.isSpent, budget.enter() else { return true }
        defer { budget.leave() }
        budget.spend()
        switch shape {
        case .word:
            return before.word(0) == after.word(0)
        case .real:
            guard let old = before.word(0), let new = after.word(0) else { return false }
            return Double(bitPattern: UInt64(bitPattern: Int64(old))) == Double(bitPattern: UInt64(bitPattern: Int64(new)))
        case .text:
            return textsAreEqual(before.reference(0) ?? nil, after.reference(0) ?? nil, budget: &budget)
        case .object:
            return before.reference(0) == after.reference(0)
        case .array(let element, let stride), .arrayOfLiveValues(let element, let stride):
            return collectionsAreEqual(before.reference(0) ?? nil, after.reference(0) ?? nil, element: element, stride: stride, unordered: false, budget: &budget)
        case .unordered(let element, let stride):
            return collectionsAreEqual(before.reference(0) ?? nil, after.reference(0) ?? nil, element: element, stride: stride, unordered: true, budget: &budget)
        case .optional(let wrapped):
            let oldTag = before.word(0) ?? 0
            guard oldTag == after.word(0) ?? 0 else { return false }
            guard oldTag != 0, let old = before.offset(by: DescribedStride(raw: 1, ref: 0)), let new = after.offset(by: DescribedStride(raw: 1, ref: 0)) else { return true }
            return valuesAreEqual(wrapped, old, new, budget: &budget)
        case .structure(let parts):
            return partsAreEqual(parts, before, after, budget: &budget)
        case .enumeration(let cases):
            let tag = before.word(0) ?? 0
            guard tag == after.word(0) ?? 0 else { return false }
            guard tag >= 0, tag < cases.count else { return true }
            return partsAreEqual(cases[tag], before, after, budget: &budget)
        case .box(let inner, let stride):
            let old = boxContents(before.reference(0) ?? nil, stride: stride)
            let new = boxContents(after.reference(0) ?? nil, stride: stride)
            guard let old, let new else { return old == nil && new == nil }
            return valuesAreEqual(inner, old, new, budget: &budget)
        case .closure:
            let old = before.reference(0) ?? nil
            let new = after.reference(0) ?? nil
            if old == new { return true }
            guard let (oldFunction, oldCaptures) = closureCaptures(old), let (newFunction, newCaptures) = closureCaptures(new),
                  oldFunction == newFunction else { return false }
            return partsAreEqual(program.closureCaptureComparisons[oldFunction]?.parts ?? [], oldCaptures, newCaptures, budget: &budget)
        case .unknown:
            return true
        }
    }

    private func partsAreEqual(_ parts: [CapturedPart], _ before: CapturedValues, _ after: CapturedValues, budget: inout CaptureBudget) -> Bool {
        for part in parts {
            guard let old = before.offset(by: part.offset), let new = after.offset(by: part.offset) else { continue }
            guard valuesAreEqual(part.shape, old, new, budget: &budget) else { return false }
        }
        return true
    }
}
