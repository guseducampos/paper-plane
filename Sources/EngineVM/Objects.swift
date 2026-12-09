import EngineBytecode

struct EnvironmentEntry {
    let key: Int
    let object: Ref
}

struct ObjectState {
    var environment: [EnvironmentEntry] = []
    var missingEnvironmentType: String?
    var settings: [Int: SettingSlot] = [:]
    var initialSettings: [String: StoredSetting] = [:]
}

extension Machine {
    func performObjectOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .makeObject:
            makeObject(registers)
        case .objectsIdentical:
            registers.resultRaw[0] = objectsAreIdentical(registers) ? 1 : 0
        case .environmentPush:
            retain(registers.refs[0])
            objects.environment.append(EnvironmentEntry(key: registers.raw[0], object: registers.refs[0]))
        case .environmentPop:
            if let entry = objects.environment.popLast() {
                heap.release(entry.object)
            }
        case .environmentRead:
            return readEnvironment(registers)
        default:
            return nil
        }
        return nil
    }

    private func objectsAreIdentical(_ registers: LibraryRegisters) -> Bool {
        let leftPresent = registers.raw[0] != 0
        let rightPresent = registers.raw[1] != 0
        guard leftPresent, rightPresent else { return leftPresent == rightPresent }
        return registers.refs[0] == registers.refs[1]
    }

    private func makeObject(_ registers: LibraryRegisters) {
        let rawCount = registers.raw[0]
        let refCount = registers.raw[1]
        let made = heap.makeObject(rawCount: rawCount, refCount: refCount)
        let storage = storagePointer(made)
        let storageRaw = storage.rawSlots
        for index in 0..<rawCount {
            storageRaw[index] = registers.raw[2 + index]
        }
        let storageRefs = storage.refSlots
        for index in 0..<refCount {
            let value = registers.refs[index]
            retain(value)
            storageRefs[index] = value
        }
        heap.release(registers.resultRefs[0])
        registers.resultRefs[0] = made
    }

    private func readEnvironment(_ registers: LibraryRegisters) -> TrapReason? {
        let key = registers.raw[0]
        let isOptional = registers.raw[1] != 0
        let found = objects.environment.last { $0.key == key }?.object
        if found == nil, !isOptional {
            objects.missingEnvironmentType = registers.string(0)
            return .missingEnvironmentObject
        }
        retain(found)
        if isOptional {
            registers.resultRaw[0] = found == nil ? 0 : 1
        }
        heap.release(registers.resultRefs[0])
        registers.resultRefs[0] = found
        return nil
    }

    func releaseEnvironment() {
        releaseSettings()
        for entry in objects.environment {
            heap.release(entry.object)
        }
        objects.environment = []
    }

    func trapDetail(for reason: TrapReason) -> String? {
        guard reason == .missingEnvironmentObject, let name = objects.missingEnvironmentType else { return nil }
        return "No Observable object of type \(name) found. A View.environment(_:) for \(name) may be missing as an ancestor of this view."
    }
}
