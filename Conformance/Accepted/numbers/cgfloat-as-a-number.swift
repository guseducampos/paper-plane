import SwiftUI

struct Metrics {
    var spacing: CGFloat = 8
    let scale: CGFloat

    func padded(_ value: CGFloat) -> CGFloat {
        value + spacing * scale
    }
}

let metrics = Metrics(scale: 1.5)
let width: CGFloat = 100
let ratio: Double = 0.25
let mixed = width * ratio
print(metrics.padded(width), mixed)
let converted = CGFloat(3)
let fromDouble = CGFloat(ratio)
print(converted / 2, fromDouble, Int(width / 3))
var size: CGFloat = 10
size += 2.5
size *= ratio
print(size, size.rounded(), CGFloat.pi > 3, Double(size) == size)
func area(_ side: Double) -> Double { side * side }
print(area(width), max(width, 50), min(size, 1))
