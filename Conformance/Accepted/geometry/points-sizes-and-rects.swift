import SwiftUI

let origin = CGPoint(x: 3, y: 4.5)
var moved = origin
moved.x += 10
moved.y = -2
print(origin, moved)
print(origin.x, origin.y, moved.x)
print(CGPoint.zero, CGSize.zero, CGRect.zero)
print(CGPoint(), CGSize(), CGRect())
let count = 7
let fromInts = CGPoint(x: count, y: count * 2)
print(fromInts)
let width: CGFloat = 120
let size = CGSize(width: width, height: 80)
print(size, size.width, size.height)
let rect = CGRect(x: 10, y: 20, width: 100, height: 50)
print(rect)
print(rect.origin, rect.size)
print(rect.minX, rect.midX, rect.maxX, rect.minY, rect.midY, rect.maxY)
print(rect.width, rect.height, rect.isEmpty)
let built = CGRect(origin: origin, size: size)
print(built, built.origin.x, built.size.height)
print(rect.insetBy(dx: 10, dy: 5))
print(rect.offsetBy(dx: -5, dy: 2.5))
print(rect.contains(CGPoint(x: 50, y: 40)), rect.contains(CGPoint(x: 5, y: 40)), rect.contains(CGPoint(x: 110, y: 70)))
print(origin == CGPoint(x: 3, y: 4.5), origin == moved, size == CGSize(width: 120, height: 80), size != .zero)
print(rect == CGRect(x: 10, y: 20, width: 100, height: 50), rect == built)
print("point \(origin) size \(size) rect \(rect)")
var mutable = rect
mutable.origin.x = 1
mutable.size.width = 2
mutable.origin = .zero
print(mutable)
let points = [CGPoint(x: 1, y: 2), CGPoint(x: 3, y: 4)]
print(points.map { $0.x + $0.y })
