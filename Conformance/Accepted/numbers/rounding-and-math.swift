import SwiftUI

let values: [Double] = [2.5, -2.5, 3.49, -0.5, 0.5, 1e300, -0.0, 7.0]
for value in values {
    print(value.rounded(), value.rounded(.up), value.rounded(.down), value.rounded(.toNearestOrEven), value.rounded(.towardZero), value.rounded(.awayFromZero))
}
let result = 12.0
print(result == result.rounded() ? String(Int(result)) : String(result))
print(7.5.truncatingRemainder(dividingBy: 2), (-7.5).truncatingRemainder(dividingBy: 2), 1.0.truncatingRemainder(dividingBy: 0))
print(pow(2.0, 10.0), pow(Double(3), 2), pow(2.5, 0.5), pow(-8.0, 1.0 / 3.0), sqrt(16.0), sqrt(-1.0), sqrt(2))
print(sin(0.0), cos(0.0), sin(Double.pi / 2), cos(1e300))
print(floor(2.7), floor(-2.7), ceil(2.1), ceil(-2.1), floor(5))
print(Double.pi, Double.pi * 2, Int.max, Int.min)
let nan = 0.0 / 0.0
let infinite = 1.0 / 0.0
print(nan.isNaN, nan.isFinite, infinite.isInfinite, infinite.isFinite, 3.0.isNaN, 3.0.isFinite)
print((-3.5).magnitude, 2.0.squareRoot())
print(10.isMultiple(of: 5), 10.isMultiple(of: 3), 0.isMultiple(of: 0), 5.isMultiple(of: 0), (-6).isMultiple(of: 3), Int.min.isMultiple(of: -1))
print(abs(-3), abs(-2.5), min(3, 4), max(2.5, 1.0))
var first = 1
var second = 2
swap(&first, &second)
print(first, second)
var flag = false
flag.toggle()
print(flag)
print(Int(2.9), Int(-2.9), Double(7), Int(Double(Int.max / 2)))
