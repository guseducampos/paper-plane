import EngineBytecode

public enum StoredSetting: Equatable, Sendable {
    case bool(Bool)
    case int(Int)
    case double(Double)
    case string(String)
}

public enum StoredSettingKind: Int, Sendable {
    case bool
    case int
    case double
    case string
    case enumeration
}

struct SettingSlot {
    let name: String
    let kind: StoredSettingKind
    let box: Ref
    let created: StoredSetting
}

extension Machine {
    func performSettingOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        guard operation == .settingBox else { return nil }
        let key = registers.raw[0]
        if let slot = objects.settings[key] {
            retain(slot.box)
            heap.release(registers.resultRefs[0])
            registers.resultRefs[0] = slot.box
            return nil
        }
        let kind = StoredSettingKind(rawValue: registers.raw[1]) ?? .int
        let name = registers.string(0)
        let box = makeSettingBox(kind: kind, initial: objects.initialSettings[name], caseCount: registers.raw[2], registers: registers)
        if heap.isOverLimit {
            heap.release(box)
            return .memoryLimitExceeded
        }
        objects.settings[key] = SettingSlot(name: name, kind: kind, box: box, created: settingValue(kind: kind, box: box))
        retain(box)
        heap.release(registers.resultRefs[0])
        registers.resultRefs[0] = box
        return nil
    }

    private func makeSettingBox(kind: StoredSettingKind, initial: StoredSetting?, caseCount: Int, registers: LibraryRegisters) -> Ref {
        let isString = kind == .string
        let box = heap.makeStorage(function: -1, rawCount: isString ? 0 : 1, refCount: isString ? 1 : 0)
        let storage = storagePointer(box)
        switch (kind, initial) {
        case (.bool, .bool(let value)?):
            storage.pointee.raw[0] = value ? 1 : 0
        case (.int, .int(let value)?):
            storage.pointee.raw[0] = value
        case (.double, .double(let value)?):
            storage.pointee.raw[0] = doubleBits(value)
        case (.enumeration, .int(let value)?) where (0..<caseCount).contains(value):
            storage.pointee.raw[0] = value
        case (.string, .string(let value)?):
            storage.pointee.refs[0] = heap.makeString(value)
        case (.string, _):
            let value = registers.refs[1]
            retain(value)
            storage.pointee.refs[0] = value
        default:
            storage.pointee.raw[0] = registers.raw[3]
        }
        return box
    }

    public var initialSettings: [String: StoredSetting] {
        get { objects.initialSettings }
        set { objects.initialSettings = newValue }
    }

    public func currentSettings() -> [String: (created: StoredSetting, current: StoredSetting)] {
        var values: [String: (created: StoredSetting, current: StoredSetting)] = [:]
        for slot in objects.settings.values {
            values[slot.name] = (slot.created, settingValue(kind: slot.kind, box: slot.box))
        }
        return values
    }

    private func settingValue(kind: StoredSettingKind, box: Ref) -> StoredSetting {
        let storage = storagePointer(box)
        switch kind {
        case .bool: return .bool(storage.pointee.raw[0] != 0)
        case .int, .enumeration: return .int(storage.pointee.raw[0])
        case .double: return .double(doubleValue(storage.pointee.raw[0]))
        case .string: return .string(stringValue(storage.pointee.refs[0]))
        }
    }

    func releaseSettings() {
        for slot in objects.settings.values {
            heap.release(slot.box)
        }
        objects.settings = [:]
    }
}
