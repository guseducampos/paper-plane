let zero = 5
extension Int {
    func isAbove(_ floor: Int = zero) -> Bool { self > floor }
}
print(3.isAbove())
