struct Never: Equatable {
    static func == (lhs: Never, rhs: Never) -> Bool {
        false
    }
}

let values = [Never()]
print(values == values)
