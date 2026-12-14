public struct Code: Equatable {
    public let raw: Int
    static func == (lhs: Code, rhs: Code) -> Bool { lhs.raw % 10 == rhs.raw % 10 }
}

print(Code(raw: 1) == Code(raw: 11))
