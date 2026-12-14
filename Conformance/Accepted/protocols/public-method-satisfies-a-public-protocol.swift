public protocol Greeter {
    func greet() -> String
}

public struct Polite: Greeter {
    public init() {}
    public func greet() -> String { "hello" }
}

print(Polite().greet())
