import EngineBytecode

private let largestPathNumber = 1e9

private func isDrawable(_ value: Double) -> Bool {
    value.isFinite && abs(value) <= largestPathNumber
}

extension Machine {
    func performPathOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .pathAppend:
            return appendPathSegment(registers)
        case .pathAppendLines:
            return appendPathLines(registers)
        case .gestureField:
            let field = currentGesturePayload.field(registers.raw[0])
            registers.resultRaw.pointee = doubleBits(field)
            return nil
        case .canvasTransform:
            return appendCanvasTransform(registers)
        case .canvasClip:
            return appendCanvasClip(registers)
        case .canvasFill:
            return recordCanvasFill(registers)
        case .canvasStroke:
            return recordCanvasStroke(registers)
        case .canvasStrokeStyle:
            return recordCanvasStrokeStyle(registers)
        case .canvasDrawText:
            return recordCanvasDrawText(registers)
        default:
            return nil
        }
    }

    private func appendCanvasTransform(_ registers: LibraryRegisters) -> TrapReason? {
        let op = registers.raw[0]
        var numbers: [Double]
        switch op {
        case 1, 2:
            let a = registers.double(1)
            let b = registers.double(2)
            guard isDrawable(a), isDrawable(b) else { return .invalidPathNumber }
            numbers = [Double(op), a, b]
        case 3:
            let angle = registers.double(1)
            guard isDrawable(angle) else { return .invalidPathNumber }
            numbers = [3, angle]
        default:
            return .invalidPathNumber
        }
        return appendPathNumbers(numbers, to: registers.place)
    }

    private func appendCanvasClip(_ registers: LibraryRegisters) -> TrapReason? {
        guard let pathRef = registers.refs[0] else { return .invalidViewArgument }
        let pathArray = arrayPointer(pathRef)
        let count = pathArray.pointee.count
        guard count + 2 <= maximumPathNumbers else { return .pathTooLarge }
        var numbers: [Double] = [4, Double(count)]
        numbers.reserveCapacity(count + 2)
        if count > 0, let raw = pathArray.pointee.raw {
            for index in 0..<count {
                let value = doubleValue(raw[index])
                guard isDrawable(value) else { return .invalidPathNumber }
                numbers.append(value)
            }
        }
        return appendPathNumbers(numbers, to: registers.place)
    }

    private func readDoubleArray(_ ref: Ref) -> [Double]? {
        guard let ref, ref.pointee.kind == .array else { return nil }
        let array = arrayPointer(ref)
        let count = array.pointee.count
        guard count <= maximumPathNumbers else { return nil }
        var values: [Double] = []
        values.reserveCapacity(count)
        if count > 0, let raw = array.pointee.raw {
            for index in 0..<count {
                let value = doubleValue(raw[index])
                guard isDrawable(value) else { return nil }
                values.append(value)
            }
        }
        return values
    }

    private func appendCanvasHeader(op: Double, opacity: Double, transforms: [Double], extraCount: Int) -> TrapReason? {
        guard canvasRecording.active else { return .invalidViewArgument }
        guard isDrawable(opacity) else { return .invalidPathNumber }
        let needed = 3 + transforms.count + extraCount
        guard canvasRecording.commands.count + needed <= maximumPathNumbers else { return .pathTooLarge }
        canvasRecording.commands.append(op)
        canvasRecording.commands.append(opacity)
        canvasRecording.commands.append(Double(transforms.count))
        canvasRecording.commands.append(contentsOf: transforms)
        chargeWork(bytes: needed * 8)
        return nil
    }

    private func appendCanvasNode(_ ref: Ref) -> (Int?, TrapReason?) {
        guard canvasRecording.nodes.count < maximumCanvasNodes else { return (nil, .pathTooLarge) }
        guard let node = readPureValueNode(ref) else { return (nil, .invalidViewArgument) }
        let index = canvasRecording.nodes.count
        canvasRecording.nodes.append(node)
        return (index, nil)
    }

    private func recordCanvasFill(_ registers: LibraryRegisters) -> TrapReason? {
        guard let transforms = readDoubleArray(registers.refs[0]),
              let path = readDoubleArray(registers.refs[1]) else { return .pathTooLarge }
        let opacity = registers.double(0)
        let eoFill = registers.raw[1] != 0 ? 1.0 : 0.0
        let antialiased = registers.raw[2] != 0 ? 1.0 : 0.0
        let (colorIndex, nodeError) = appendCanvasNode(registers.refs[2])
        if let nodeError { return nodeError }
        guard let colorIndex else { return .invalidViewArgument }
        if let headerError = appendCanvasHeader(op: 1, opacity: opacity, transforms: transforms, extraCount: 4 + path.count) {
            return headerError
        }
        canvasRecording.commands.append(Double(colorIndex))
        canvasRecording.commands.append(eoFill)
        canvasRecording.commands.append(antialiased)
        canvasRecording.commands.append(Double(path.count))
        canvasRecording.commands.append(contentsOf: path)
        return nil
    }

    private func recordCanvasStroke(_ registers: LibraryRegisters) -> TrapReason? {
        guard let transforms = readDoubleArray(registers.refs[0]),
              let path = readDoubleArray(registers.refs[1]) else { return .pathTooLarge }
        let opacity = registers.double(0)
        let lineWidth = registers.double(1)
        guard isDrawable(lineWidth) else { return .invalidPathNumber }
        let (colorIndex, nodeError) = appendCanvasNode(registers.refs[2])
        if let nodeError { return nodeError }
        guard let colorIndex else { return .invalidViewArgument }
        if let headerError = appendCanvasHeader(op: 2, opacity: opacity, transforms: transforms, extraCount: 3 + path.count) {
            return headerError
        }
        canvasRecording.commands.append(Double(colorIndex))
        canvasRecording.commands.append(lineWidth)
        canvasRecording.commands.append(Double(path.count))
        canvasRecording.commands.append(contentsOf: path)
        return nil
    }

    private func recordCanvasStrokeStyle(_ registers: LibraryRegisters) -> TrapReason? {
        guard let transforms = readDoubleArray(registers.refs[0]),
              let path = readDoubleArray(registers.refs[1]) else { return .pathTooLarge }
        let opacity = registers.double(0)
        let (colorIndex, colorError) = appendCanvasNode(registers.refs[2])
        if let colorError { return colorError }
        let (styleIndex, styleError) = appendCanvasNode(registers.refs[3])
        if let styleError { return styleError }
        guard let colorIndex, let styleIndex else { return .invalidViewArgument }
        if let headerError = appendCanvasHeader(op: 3, opacity: opacity, transforms: transforms, extraCount: 3 + path.count) {
            return headerError
        }
        canvasRecording.commands.append(Double(colorIndex))
        canvasRecording.commands.append(Double(styleIndex))
        canvasRecording.commands.append(Double(path.count))
        canvasRecording.commands.append(contentsOf: path)
        return nil
    }

    private func recordCanvasDrawText(_ registers: LibraryRegisters) -> TrapReason? {
        guard let transforms = readDoubleArray(registers.refs[0]) else { return .pathTooLarge }
        let opacity = registers.double(0)
        let x = registers.double(1)
        let y = registers.double(2)
        let anchorX = registers.double(3)
        let anchorY = registers.double(4)
        guard isDrawable(x), isDrawable(y), isDrawable(anchorX), isDrawable(anchorY) else { return .invalidPathNumber }
        let (textIndex, textError) = appendCanvasNode(registers.refs[1])
        if let textError { return textError }
        guard let textIndex else { return .invalidViewArgument }
        if let headerError = appendCanvasHeader(op: 4, opacity: opacity, transforms: transforms, extraCount: 5) {
            return headerError
        }
        canvasRecording.commands.append(Double(textIndex))
        canvasRecording.commands.append(x)
        canvasRecording.commands.append(y)
        canvasRecording.commands.append(anchorX)
        canvasRecording.commands.append(anchorY)
        return nil
    }

    private func appendPathSegment(_ registers: LibraryRegisters) -> TrapReason? {
        let command = registers.raw[0]
        guard let count = PathSegmentLayout.operandCount(command) else { return .invalidPathNumber }
        var numbers = [Double(command)]
        numbers.reserveCapacity(count + 1)
        for operand in 0..<count {
            if PathSegmentLayout.isFlag(command, operand: operand) {
                numbers.append(Double(registers.raw[1 + operand] != 0 ? 1 : 0))
                continue
            }
            let value = registers.double(1 + operand)
            guard isDrawable(value) else { return .invalidPathNumber }
            numbers.append(value)
        }
        return appendPathNumbers(numbers, to: registers.place)
    }

    private func appendPathLines(_ registers: LibraryRegisters) -> TrapReason? {
        let points = arrayPointer(registers.refs[0])
        let count = points.pointee.count
        guard count * 2 + 2 <= maximumPathNumbers else { return .pathTooLarge }
        var numbers = [13, Double(count)]
        numbers.reserveCapacity(count * 2 + 2)
        if count > 0, let raw = points.pointee.raw {
            let stride = Int(points.pointee.rawStride)
            for index in 0..<count {
                for coordinate in 0..<2 {
                    let value = doubleValue(raw[index * stride + coordinate])
                    guard isDrawable(value) else { return .invalidPathNumber }
                    numbers.append(value)
                }
            }
        }
        return appendPathNumbers(numbers, to: registers.place)
    }

    private func appendPathNumbers(_ numbers: [Double], to place: UnsafeMutablePointer<Ref>) -> TrapReason? {
        let existing = arrayPointer(place.pointee).pointee.count
        guard existing + numbers.count <= maximumPathNumbers else { return .pathTooLarge }
        guard numbers.count * 8 <= remainingBytes() else { return .memoryLimitExceeded }
        if existing == 0, arrayPointer(place.pointee).pointee.rawStride != 1 {
            let made = heap.makeArray(rawStride: 1, refStride: 0, capacity: numbers.count)
            heap.release(place.pointee)
            place.pointee = made
        } else if place.pointee.unsafelyUnwrapped.pointee.referenceCount > 1 {
            chargeCopy(of: arrayPointer(place.pointee))
            let copy = heap.copyArray(arrayPointer(place.pointee), extraCapacity: numbers.count)
            heap.release(place.pointee)
            place.pointee = copy
        }
        let target = arrayPointer(place.pointee)
        if target.pointee.capacity < existing + numbers.count {
            heap.reserve(target, capacity: max(target.pointee.capacity * 2, existing + numbers.count))
        }
        guard let raw = target.pointee.raw, target.pointee.rawStride == 1 else { return .invalidViewArgument }
        for (offset, value) in numbers.enumerated() {
            (raw + existing + offset).initialize(to: doubleBits(value))
        }
        target.pointee.count = existing + numbers.count
        chargeWork(bytes: numbers.count * 8)
        return nil
    }
}
