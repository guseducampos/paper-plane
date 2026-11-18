func store<U: Sendable>(_ value: U) -> String { "\(value)" }
func wrap<T>(_ value: T) -> String { store(value) }
print(wrap(1))
