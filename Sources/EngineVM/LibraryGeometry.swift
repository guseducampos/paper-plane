import CoreGraphics
import EngineBytecode

private let geometryOperations: Set<LibraryOperation> = [
    .rectNumber, .rectIsEmpty, .rectTransform, .rectContainsPoint, .rectEqual, .geometryDescription,
]

private func rect(_ registers: LibraryRegisters, _ start: Int) -> CGRect {
    CGRect(x: registers.double(start), y: registers.double(start + 1), width: registers.double(start + 2), height: registers.double(start + 3))
}

private func point(_ registers: LibraryRegisters, _ start: Int) -> CGPoint {
    CGPoint(x: registers.double(start), y: registers.double(start + 1))
}

private func rectNumber(_ rect: CGRect, _ selector: Int) -> CGFloat {
    switch selector {
    case 0: rect.minX
    case 1: rect.midX
    case 2: rect.maxX
    case 3: rect.minY
    case 4: rect.midY
    case 5: rect.maxY
    case 6: rect.width
    default: rect.height
    }
}

private func geometryDescription(_ kind: Int, _ registers: LibraryRegisters) -> String {
    switch kind {
    case 0: String(describing: point(registers, 1))
    case 1: String(describing: CGSize(width: registers.double(1), height: registers.double(2)))
    default: String(describing: rect(registers, 1))
    }
}

extension Machine {
    func performGeometryOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        guard geometryOperations.contains(operation) else { return nil }
        switch operation {
        case .rectNumber:
            registers.resultRaw[0] = doubleBits(Double(rectNumber(rect(registers, 0), registers.raw[4])))
        case .rectIsEmpty:
            registers.resultRaw[0] = rect(registers, 0).isEmpty ? 1 : 0
        case .rectTransform:
            let source = rect(registers, 0)
            let dx = registers.double(4)
            let dy = registers.double(5)
            storeRect(registers.raw[6] == 0 ? source.insetBy(dx: dx, dy: dy) : source.offsetBy(dx: dx, dy: dy), registers.resultRaw)
        case .rectContainsPoint:
            registers.resultRaw[0] = rect(registers, 0).contains(point(registers, 4)) ? 1 : 0
        case .rectEqual:
            registers.resultRaw[0] = rect(registers, 0) == rect(registers, 4) ? 1 : 0
        default:
            storeString(geometryDescription(registers.raw[0], registers), into: registers.resultRefs)
        }
        return nil
    }

    private func storeRect(_ rect: CGRect, _ result: UnsafeMutablePointer<Int>) {
        result[0] = doubleBits(Double(rect.origin.x))
        result[1] = doubleBits(Double(rect.origin.y))
        result[2] = doubleBits(Double(rect.size.width))
        result[3] = doubleBits(Double(rect.size.height))
    }
}
