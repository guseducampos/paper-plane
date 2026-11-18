struct JournaledSet<Element: Hashable>: ExpressibleByArrayLiteral {
    private(set) var elements: Set<Element>
    private var added: [Element] = []
    private var isRecording = false

    init(arrayLiteral elements: Element...) {
        self.elements = Set(elements)
    }

    var mark: Int { added.count }
    var isEmpty: Bool { elements.isEmpty }
    var count: Int { elements.count }
    var journalLength: Int { added.count }

    func contains(_ element: Element) -> Bool {
        elements.contains(element)
    }

    @discardableResult
    mutating func insert(_ element: Element) -> (inserted: Bool, memberAfterInsert: Element) {
        let result = elements.insert(element)
        if result.inserted, isRecording {
            added.append(element)
        }
        return result
    }

    mutating func startRecording() {
        isRecording = true
    }

    mutating func stopRecording() {
        isRecording = false
        added.removeAll(keepingCapacity: true)
    }

    mutating func rollBack(to mark: Int) {
        while added.count > mark {
            elements.remove(added.removeLast())
        }
    }
}

struct JournaledDictionary<Key: Hashable, Value>: ExpressibleByDictionaryLiteral {
    private(set) var storage: [Key: Value]
    private var replaced: [(key: Key, previous: Value?)] = []
    private var keysRecordedSinceTheLastMark: Set<Key> = []
    private var isRecording = false

    init(dictionaryLiteral elements: (Key, Value)...) {
        storage = Dictionary(elements, uniquingKeysWith: { _, last in last })
    }

    var isEmpty: Bool { storage.isEmpty }
    var values: Dictionary<Key, Value>.Values { storage.values }
    var journalLength: Int { replaced.count }

    mutating func mark() -> Int {
        keysRecordedSinceTheLastMark.removeAll(keepingCapacity: true)
        return replaced.count
    }

    subscript(key: Key) -> Value? {
        get { storage[key] }
        _modify {
            recordPreviousValue(of: key)
            yield &storage[key]
        }
    }

    subscript(key: Key, default defaultValue: @autoclosure () -> Value) -> Value {
        get { storage[key] ?? defaultValue() }
        _modify {
            recordPreviousValue(of: key)
            yield &storage[key, default: defaultValue()]
        }
    }

    private mutating func recordPreviousValue(of key: Key) {
        guard isRecording, keysRecordedSinceTheLastMark.insert(key).inserted else { return }
        replaced.append((key, storage[key]))
    }

    mutating func startRecording() {
        isRecording = true
    }

    mutating func stopRecording() {
        isRecording = false
        replaced.removeAll(keepingCapacity: true)
        keysRecordedSinceTheLastMark.removeAll(keepingCapacity: true)
    }

    mutating func rollBack(to mark: Int) {
        while replaced.count > mark {
            let last = replaced.removeLast()
            storage[last.key] = last.previous
        }
        keysRecordedSinceTheLastMark.removeAll(keepingCapacity: true)
    }
}
