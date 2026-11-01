public struct SourceMap: Sendable {
    private let lineStarts: [Int32]

    public init(source: String) {
        var starts: [Int32] = [0]
        var offset: Int32 = 0
        for byte in source.utf8 {
            offset += 1
            if byte == UInt8(ascii: "\n") {
                starts.append(offset)
            }
        }
        lineStarts = starts
    }

    public func position(atUTF8Offset offset: Int32) -> SourcePosition {
        var low = 0
        var high = lineStarts.count - 1
        while low < high {
            let middle = (low + high + 1) / 2
            if lineStarts[middle] <= offset {
                low = middle
            } else {
                high = middle - 1
            }
        }
        return SourcePosition(line: low + 1, column: Int(offset - lineStarts[low]) + 1)
    }
}
