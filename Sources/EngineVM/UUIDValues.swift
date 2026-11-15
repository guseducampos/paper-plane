import EngineBytecode

extension Machine {
    @inline(never)
    func performUUID(
        _ instruction: Instruction,
        _ extended: Instruction,
        raw: UnsafeMutablePointer<Int>,
        refs: UnsafeMutablePointer<Ref>
    ) {
        let a = Int(instruction.a)
        let b = Int(instruction.b)
        switch UUIDOperation(rawValue: extended.a) {
        case .random:
            let value = randomUUID()
            raw[a] = value.high
            raw[a + 1] = value.low
        case .string:
            let text = heap.makeString(uuidString(high: raw[b], low: raw[b + 1]))
            heap.release(refs[a])
            refs[a] = text
        case .parse:
            if let value = parsedUUID(stringValue(refs[b])) {
                raw[a] = 1
                raw[a + 1] = value.high
                raw[a + 2] = value.low
            } else {
                raw[a] = 0
                raw[a + 1] = 0
                raw[a + 2] = 0
            }
        case nil:
            break
        }
    }
}

private let versionMask: UInt64 = 0xFFFF_FFFF_FFFF_0FFF
private let versionFour: UInt64 = 0x0000_0000_0000_4000
private let variantMask: UInt64 = 0x3FFF_FFFF_FFFF_FFFF
private let variantRFC4122: UInt64 = 0x8000_0000_0000_0000

func randomUUID() -> (high: Int, low: Int) {
    var generator = SystemRandomNumberGenerator()
    let high = (generator.next() & versionMask) | versionFour
    let low = (generator.next() & variantMask) | variantRFC4122
    return (Int(bitPattern: UInt(high)), Int(bitPattern: UInt(low)))
}

private let hexDigits = Array("0123456789ABCDEF".utf8)

func uuidString(high: Int, low: Int) -> String {
    var bytes: [UInt8] = []
    bytes.reserveCapacity(36)
    appendHex(UInt64(UInt(bitPattern: high)), into: &bytes, dashesAfter: [8, 12])
    bytes.append(UInt8(ascii: "-"))
    appendHex(UInt64(UInt(bitPattern: low)), into: &bytes, dashesAfter: [4])
    return String(decoding: bytes, as: UTF8.self)
}

private func appendHex(_ value: UInt64, into bytes: inout [UInt8], dashesAfter breaks: [Int]) {
    for digit in 0..<16 {
        if breaks.contains(digit) {
            bytes.append(UInt8(ascii: "-"))
        }
        let nibble = Int((value >> UInt64(60 - digit * 4)) & 0xF)
        bytes.append(hexDigits[nibble])
    }
}

private let dashPositions: Set<Int> = [8, 13, 18, 23]

func parsedUUID(_ text: String) -> (high: Int, low: Int)? {
    let bytes = Array(text.utf8.prefix { $0 != 0 })
    guard bytes.count == 36 else { return nil }
    var high: UInt64 = 0
    var low: UInt64 = 0
    var digits = 0
    for (index, byte) in bytes.enumerated() {
        if dashPositions.contains(index) {
            guard byte == UInt8(ascii: "-") else { return nil }
            continue
        }
        guard let nibble = hexValue(byte) else { return nil }
        if digits < 16 {
            high = high << 4 | UInt64(nibble)
        } else {
            low = low << 4 | UInt64(nibble)
        }
        digits += 1
    }
    return (Int(bitPattern: UInt(high)), Int(bitPattern: UInt(low)))
}

private func hexValue(_ byte: UInt8) -> UInt8? {
    switch byte {
    case UInt8(ascii: "0")...UInt8(ascii: "9"): byte - UInt8(ascii: "0")
    case UInt8(ascii: "a")...UInt8(ascii: "f"): byte - UInt8(ascii: "a") + 10
    case UInt8(ascii: "A")...UInt8(ascii: "F"): byte - UInt8(ascii: "A") + 10
    default: nil
    }
}
