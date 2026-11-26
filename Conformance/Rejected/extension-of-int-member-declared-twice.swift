extension Int {
    var isOdd: Bool { self % 2 == 1 }
}

extension Int {
    var isOdd: Bool { self % 2 != 0 }
}
print(3.isOdd)
