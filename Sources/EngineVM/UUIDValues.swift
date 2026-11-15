import EngineBytecode
import Foundation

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

func parsedUUID(_ text: String) -> (high: Int, low: Int)? {
    guard let value = UUID(uuidString: text) else { return nil }
    let (high, low) = withUnsafeBytes(of: value.uuid) { bytes in
        (bigEndianWord(bytes[0..<8]), bigEndianWord(bytes[8..<16]))
    }
    return (Int(bitPattern: UInt(high)), Int(bitPattern: UInt(low)))
}

private func bigEndianWord(_ bytes: Slice<UnsafeRawBufferPointer>) -> UInt64 {
    bytes.reduce(0) { $0 << 8 | UInt64($1) }
}
