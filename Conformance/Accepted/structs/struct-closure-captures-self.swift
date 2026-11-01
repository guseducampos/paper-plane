struct Scale {
    var factor: Int

    func makeMultiplier() -> (Int) -> Int {
        return { value in value * self.factor }
    }

    func makeImplicitMultiplier() -> (Int) -> Int {
        let captured = factor
        return { value in value * captured }
    }

    mutating func grow() {
        factor += 1
    }
}
var scale = Scale(factor: 2)
let multiplier = scale.makeMultiplier()
let implicitMultiplier = scale.makeImplicitMultiplier()
print(multiplier(10), implicitMultiplier(10))
scale.grow()
scale.grow()
print(scale.factor)
print(multiplier(10), implicitMultiplier(10))
let later = scale.makeMultiplier()
print(later(10))
scale.grow()
print(later(10), scale.makeMultiplier()(10))
