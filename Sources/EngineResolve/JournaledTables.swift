struct JournaledSet<Element: Hashable>: ExpressibleByArrayLiteral {
    private(set) var elements: Set<Element>
    private var added: [Element] = []

    init(arrayLiteral elements: Element...) {
        self.elements = Set(elements)
    }

    var mark: Int { added.count }
    var isEmpty: Bool { elements.isEmpty }
    var count: Int { elements.count }

    func contains(_ element: Element) -> Bool {
        elements.contains(element)
    }

    @discardableResult
    mutating func insert(_ element: Element) -> (inserted: Bool, memberAfterInsert: Element) {
        let result = elements.insert(element)
        if result.inserted {
            added.append(element)
        }
        return result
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

    init(dictionaryLiteral elements: (Key, Value)...) {
        storage = Dictionary(elements, uniquingKeysWith: { _, last in last })
    }

    var mark: Int { replaced.count }
    var isEmpty: Bool { storage.isEmpty }
    var values: Dictionary<Key, Value>.Values { storage.values }

    subscript(key: Key) -> Value? {
        get { storage[key] }
        set {
            replaced.append((key, storage[key]))
            storage[key] = newValue
        }
    }

    subscript(key: Key, default defaultValue: @autoclosure () -> Value) -> Value {
        get { storage[key] ?? defaultValue() }
        set { self[key] = newValue }
    }

    mutating func rollBack(to mark: Int) {
        while replaced.count > mark {
            let last = replaced.removeLast()
            storage[last.key] = last.previous
        }
    }
}
