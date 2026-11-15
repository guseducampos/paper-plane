struct Picky: Equatable {
    var value: Int
    private static func != (lhs: Picky, rhs: Picky) -> Bool { print("custom !="); return true }
}

print(Picky(value: 1) != Picky(value: 1))
