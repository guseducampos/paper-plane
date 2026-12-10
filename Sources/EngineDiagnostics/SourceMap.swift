public struct SourceMap: Sendable {
    private struct FileEntry: Sendable {
        let name: String?
        let baseOffset: Int32
        let lineStarts: [Int32]
    }

    private let entries: [FileEntry]

    public init(source: String) {
        entries = [FileEntry(name: nil, baseOffset: 0, lineStarts: Self.computeLineStarts(of: source))]
    }

    public init(files: [SourceFile]) {
        guard !files.isEmpty else {
            entries = [FileEntry(name: nil, baseOffset: 0, lineStarts: [0])]
            return
        }
        var built: [FileEntry] = []
        built.reserveCapacity(files.count)
        var base: Int32 = 0
        for file in files {
            let starts = Self.computeLineStarts(of: file.content)
            built.append(FileEntry(name: file.name, baseOffset: base, lineStarts: starts))
            base += Int32(file.content.utf8.count) + 1
        }
        entries = built
    }

    public var fileCount: Int {
        entries.count
    }

    public func baseOffset(ofFile index: Int) -> Int32 {
        guard index >= 0, index < entries.count else { return 0 }
        return entries[index].baseOffset
    }

    public func fileIndex(atUTF8Offset offset: Int32) -> Int {
        if entries.count == 1 { return 0 }
        var low = 0
        var high = entries.count - 1
        while low < high {
            let middle = (low + high + 1) / 2
            if entries[middle].baseOffset <= offset {
                low = middle
            } else {
                high = middle - 1
            }
        }
        return low
    }

    public func position(atUTF8Offset offset: Int32) -> SourcePosition {
        let entry = entries[fileIndex(atUTF8Offset: offset)]
        let localOffset = max(0, offset - entry.baseOffset)
        let lineStarts = entry.lineStarts
        var low = 0
        var high = lineStarts.count - 1
        while low < high {
            let middle = (low + high + 1) / 2
            if lineStarts[middle] <= localOffset {
                low = middle
            } else {
                high = middle - 1
            }
        }
        return SourcePosition(file: entry.name, line: low + 1, column: Int(localOffset - lineStarts[low]) + 1)
    }

    private static func computeLineStarts(of source: String) -> [Int32] {
        var starts: [Int32] = [0]
        var offset: Int32 = 0
        for byte in source.utf8 {
            offset += 1
            if byte == UInt8(ascii: "\n") {
                starts.append(offset)
            }
        }
        return starts
    }
}
