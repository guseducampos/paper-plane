extension Int {
    var magnitude: Int { self < 0 ? -self : self }
}
print((-3).magnitude)
