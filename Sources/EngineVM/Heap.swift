let objectStorageFunction: Int32 = -4
private let cycleReleaseGuard: Int32 = 1 << 24

enum ObjectKind: Int32 {
    case string
    case array
    case storage
}

struct ObjectHeader {
    var referenceCount: Int32
    var kind: ObjectKind
}

typealias ObjectPointer = UnsafeMutablePointer<ObjectHeader>
typealias Ref = ObjectPointer?

struct StringObject {
    var header: ObjectHeader
    var value: String
}

struct ArrayObject {
    var header: ObjectHeader
    var rawStride: Int32
    var refStride: Int32
    var count: Int
    var capacity: Int
    var raw: UnsafeMutablePointer<Int>?
    var refs: UnsafeMutablePointer<Ref>?
}

struct StorageObject {
    var header: ObjectHeader
    var modifiedSlots: UInt64
    var function: Int32
    var rawCount: Int32
    var refCount: Int32
}

extension UnsafeMutablePointer where Pointee == StorageObject {
    @inline(__always)
    var rawSlots: UnsafeMutablePointer<Int> {
        UnsafeMutableRawPointer(self)
            .advanced(by: MemoryLayout<StorageObject>.stride)
            .assumingMemoryBound(to: Int.self)
    }

    @inline(__always)
    var refSlots: UnsafeMutablePointer<Ref> {
        UnsafeMutableRawPointer(self)
            .advanced(by: MemoryLayout<StorageObject>.stride + Int(pointee.rawCount) * MemoryLayout<Int>.stride)
            .assumingMemoryBound(to: Ref.self)
    }
}

extension StorageObject {
    var isBeingModified: Bool {
        get { modifiedSlots != 0 }
        set { modifiedSlots = newValue ? .max : 0 }
    }
}

@inline(__always)
func rawSlotAccessBit(_ slot: Int) -> UInt64 {
    slot < 32 ? 1 << UInt64(slot) : .max
}

@inline(__always)
func refSlotAccessBit(_ slot: Int) -> UInt64 {
    slot < 32 ? 1 << UInt64(slot + 32) : .max
}

@inline(never)
func hasRawSlotAccessConflict(_ modified: UInt64, slot: Int) -> Bool {
    modified & rawSlotAccessBit(slot) != 0
}

@inline(never)
func hasRefSlotAccessConflict(_ modified: UInt64, slot: Int) -> Bool {
    modified & refSlotAccessBit(slot) != 0
}

@inline(__always)
func retain(_ reference: Ref) {
    guard let reference else { return }
    reference.pointee.referenceCount &+= 1
}

@inline(__always)
func stringValue(_ reference: Ref) -> String {
    UnsafeMutableRawPointer(reference.unsafelyUnwrapped)
        .assumingMemoryBound(to: StringObject.self)
        .pointee.value
}

@inline(__always)
func arrayPointer(_ reference: Ref) -> UnsafeMutablePointer<ArrayObject> {
    UnsafeMutableRawPointer(reference.unsafelyUnwrapped).assumingMemoryBound(to: ArrayObject.self)
}

@inline(__always)
func storagePointer(_ reference: Ref) -> UnsafeMutablePointer<StorageObject> {
    UnsafeMutableRawPointer(reference.unsafelyUnwrapped).assumingMemoryBound(to: StorageObject.self)
}

public struct HeapStatistics: Sendable, Equatable {
    public var liveObjects: Int
    public var liveBytes: Int
}

struct Heap {
    private(set) var liveObjects = 0
    private(set) var liveBytes = 0
    var chargedBytes = 0
    let maximumBytes: Int
    private var pendingDestruction: [ObjectPointer] = []
    private var isDestroying = false
    private var objects: Set<ObjectPointer> = []

    init(maximumBytes: Int) {
        self.maximumBytes = maximumBytes
    }

    var isOverLimit: Bool {
        liveBytes + chargedBytes > maximumBytes
    }

    var statistics: HeapStatistics {
        HeapStatistics(liveObjects: liveObjects, liveBytes: liveBytes)
    }

    mutating func makeString(_ value: String) -> Ref {
        let object = UnsafeMutablePointer<StringObject>.allocate(capacity: 1)
        object.initialize(to: StringObject(header: ObjectHeader(referenceCount: 1, kind: .string), value: value))
        liveObjects += 1
        track(bytes: MemoryLayout<StringObject>.size + value.utf8.count)
        return UnsafeMutableRawPointer(object).assumingMemoryBound(to: ObjectHeader.self)
    }

    mutating func makeArray(rawStride: Int, refStride: Int, capacity: Int = 0) -> Ref {
        let object = UnsafeMutablePointer<ArrayObject>.allocate(capacity: 1)
        object.initialize(
            to: ArrayObject(
                header: ObjectHeader(referenceCount: 1, kind: .array),
                rawStride: Int32(rawStride),
                refStride: Int32(refStride),
                count: 0,
                capacity: 0,
                raw: nil,
                refs: nil
            )
        )
        liveObjects += 1
        track(bytes: MemoryLayout<ArrayObject>.size)
        if capacity > 0 {
            reserve(object, capacity: capacity)
        }
        return UnsafeMutableRawPointer(object).assumingMemoryBound(to: ObjectHeader.self)
    }

    mutating func makeStorage(function: Int32, rawCount: Int, refCount: Int) -> Ref {
        let headerBytes = MemoryLayout<StorageObject>.stride
        let rawBytes = rawCount * MemoryLayout<Int>.stride
        let refBytes = refCount * MemoryLayout<Ref>.stride
        let totalBytes = headerBytes + rawBytes + refBytes
        let base = UnsafeMutableRawPointer.allocate(
            byteCount: totalBytes,
            alignment: MemoryLayout<StorageObject>.alignment
        )
        let raw = (base + headerBytes).bindMemory(to: Int.self, capacity: rawCount)
        if rawCount > 0 {
            raw.initialize(repeating: 0, count: rawCount)
        }
        let refs = (base + headerBytes + rawBytes).bindMemory(to: Ref.self, capacity: refCount)
        if refCount > 0 {
            refs.initialize(repeating: nil, count: refCount)
        }
        let object = base.bindMemory(to: StorageObject.self, capacity: 1)
        object.initialize(
            to: StorageObject(
                header: ObjectHeader(referenceCount: 1, kind: .storage),
                modifiedSlots: 0,
                function: function,
                rawCount: Int32(rawCount),
                refCount: Int32(refCount)
            )
        )
        liveObjects += 1
        track(bytes: totalBytes)
        return base.assumingMemoryBound(to: ObjectHeader.self)
    }

    mutating func makeObject(rawCount: Int, refCount: Int) -> Ref {
        let made = makeStorage(function: objectStorageFunction, rawCount: rawCount, refCount: refCount)
        if let made {
            objects.insert(made)
        }
        return made
    }

    mutating func releaseObjectCycles() {
        let remaining = Array(objects)
        guard !remaining.isEmpty else { return }
        for object in remaining {
            object.pointee.referenceCount &+= cycleReleaseGuard
        }
        for object in remaining {
            let storage = storagePointer(object)
            let refs = storage.refSlots
            for index in 0..<Int(storage.pointee.refCount) {
                let child = refs[index]
                refs[index] = nil
                release(child)
            }
        }
        for object in remaining {
            object.pointee.referenceCount = 1
            release(object)
        }
    }

    mutating func reserve(_ array: UnsafeMutablePointer<ArrayObject>, capacity: Int) {
        let rawStride = Int(array.pointee.rawStride)
        let refStride = Int(array.pointee.refStride)
        let count = array.pointee.count
        let previousCapacity = array.pointee.capacity

        if rawStride > 0 {
            let grown = UnsafeMutablePointer<Int>.allocate(capacity: capacity * rawStride)
            if let existing = array.pointee.raw {
                grown.moveInitialize(from: existing, count: count * rawStride)
                existing.deallocate()
            }
            array.pointee.raw = grown
        }
        if refStride > 0 {
            let grown = UnsafeMutablePointer<Ref>.allocate(capacity: capacity * refStride)
            if let existing = array.pointee.refs {
                grown.moveInitialize(from: existing, count: count * refStride)
                existing.deallocate()
            }
            array.pointee.refs = grown
        }
        array.pointee.capacity = capacity
        track(bytes: (capacity - previousCapacity) * (rawStride + refStride) * 8)
    }

    mutating func copyArray(_ source: UnsafeMutablePointer<ArrayObject>, extraCapacity: Int = 0) -> Ref {
        let count = source.pointee.count
        let rawStride = Int(source.pointee.rawStride)
        let refStride = Int(source.pointee.refStride)
        let copy = makeArray(rawStride: rawStride, refStride: refStride, capacity: count + extraCapacity)
        let target = arrayPointer(copy)
        target.pointee.count = count
        if rawStride > 0, count > 0, let raw = target.pointee.raw, let sourceRaw = source.pointee.raw {
            raw.initialize(from: sourceRaw, count: count * rawStride)
        }
        if refStride > 0, count > 0, let refs = target.pointee.refs, let sourceRefs = source.pointee.refs {
            for index in 0..<(count * refStride) {
                let element = sourceRefs[index]
                retain(element)
                (refs + index).initialize(to: element)
            }
        }
        return copy
    }

    @inline(__always)
    mutating func release(_ reference: Ref) {
        guard let reference else { return }
        reference.pointee.referenceCount &-= 1
        if reference.pointee.referenceCount == 0 {
            destroy(reference)
        }
    }

    @inline(never)
    private mutating func destroy(_ object: ObjectPointer) {
        pendingDestruction.append(object)
        guard !isDestroying else { return }
        isDestroying = true
        while let next = pendingDestruction.popLast() {
            destroyObject(next)
        }
        isDestroying = false
    }

    private mutating func destroyObject(_ object: ObjectPointer) {
        switch object.pointee.kind {
        case .string:
            let string = UnsafeMutableRawPointer(object).assumingMemoryBound(to: StringObject.self)
            track(bytes: -(MemoryLayout<StringObject>.size + string.pointee.value.utf8.count))
            string.deinitialize(count: 1)
            string.deallocate()
        case .array:
            destroyArray(arrayPointer(object))
        case .storage:
            destroyStorage(storagePointer(object))
        }
        liveObjects -= 1
    }

    private mutating func destroyArray(_ array: UnsafeMutablePointer<ArrayObject>) {
        let refCount = array.pointee.count * Int(array.pointee.refStride)
        if let refs = array.pointee.refs {
            for index in 0..<refCount {
                release(refs[index])
            }
            refs.deallocate()
        }
        array.pointee.raw?.deallocate()
        let elementBytes = array.pointee.capacity * Int(array.pointee.rawStride + array.pointee.refStride) * 8
        track(bytes: -(MemoryLayout<ArrayObject>.size + elementBytes))
        array.deinitialize(count: 1)
        array.deallocate()
    }

    private mutating func destroyStorage(_ storage: UnsafeMutablePointer<StorageObject>) {
        if storage.pointee.function == objectStorageFunction {
            objects.remove(UnsafeMutableRawPointer(storage).assumingMemoryBound(to: ObjectHeader.self))
        }
        let refCount = Int(storage.pointee.refCount)
        let rawCount = Int(storage.pointee.rawCount)
        let refs = storage.refSlots
        for index in 0..<refCount {
            release(refs[index])
        }
        if refCount > 0 {
            refs.deinitialize(count: refCount)
        }
        if rawCount > 0 {
            storage.rawSlots.deinitialize(count: rawCount)
        }
        let totalBytes = MemoryLayout<StorageObject>.stride + rawCount * MemoryLayout<Int>.stride + refCount * MemoryLayout<Ref>.stride
        track(bytes: -totalBytes)
        storage.deinitialize(count: 1)
        UnsafeMutableRawPointer(storage).deallocate()
    }

    private mutating func track(bytes: Int) {
        liveBytes += bytes
    }
}
