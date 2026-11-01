func make(_ enabled: Bool) -> ((Int) -> Int)? {
    if enabled {
        return { $0 + 100 }
    }
    return nil
}
func firstPositive(_ values: [Int]) -> Int? {
    for value in values {
        if value > 0 {
            return value
        }
    }
    return nil
}
func transform(_ value: Int?, using function: (Int) -> Int) -> Int? {
    if let value = value {
        return function(value)
    }
    return nil
}
let on = make(true)
let off = make(false)
print(on?(1))
print(off?(1))
print(on != nil, off == nil)
if let function = on {
    print(function(5))
}
if let function = off {
    print(function(5))
} else {
    print("no function")
}
print(transform(firstPositive([-1, 4]), using: { $0 * 2 }))
print(transform(firstPositive([-1, -4]), using: { $0 * 2 }))
print(transform(3) { $0 - 1 } ?? -1)
var handler: (() -> Void)? = nil
handler?()
print("handler skipped")
var calls = 0
handler = { calls += 1 }
handler?()
handler?()
print(calls)
