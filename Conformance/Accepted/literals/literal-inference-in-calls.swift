func half(_ value: Double) -> Double {
    return value / 2
}
func twice(_ value: Int) -> Int {
    return value * 2
}
func scale(_ value: Double, by factor: Double = 3) -> Double {
    return value * factor
}
func average(_ a: Double, _ b: Double) -> Double {
    return (a + b) / 2
}
func halveLiteral() -> Double {
    return 9 / 2
}
print(half(5))
print(twice(5))
print(scale(2))
print(scale(2, by: 0.5))
print(average(1, 2))
print(average(2, 2))
print(halveLiteral())
struct Sample {
    var reading: Double
    var count: Int
}
let sample = Sample(reading: 7, count: 7)
print(sample.reading, sample.count)
print(sample.reading / 2, sample.count / 2)
