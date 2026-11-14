struct Limits {
    static let maximum = 3

    func check(_ value: Int) -> Bool {
        value < maximum
    }
}
