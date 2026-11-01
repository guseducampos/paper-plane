struct Rectangle {
    var width: Int
    var height: Int
    var label: String

    init(width: Int, height: Int) {
        self.width = width
        self.height = height
        self.label = "rect \(width)x\(height)"
    }

    init(side: Int) {
        self.init(width: side, height: side)
        self.label = "square \(side)"
    }

    init() {
        self.init(side: 1)
    }
}
struct Temperature {
    var celsius: Double
    init(fahrenheit: Double) {
        celsius = (fahrenheit - 32) * 5 / 9
    }
    init(celsius: Double) {
        self.celsius = celsius
    }
}
struct Clamped {
    var value: Int
    init(_ value: Int, limit: Int = 10) {
        if value > limit {
            self.value = limit
        } else {
            self.value = value
        }
    }
}
let r = Rectangle(width: 3, height: 4)
print(r.width, r.height, r.label)
let s = Rectangle(side: 5)
print(s.width, s.height, s.label)
let u = Rectangle()
print(u.width, u.height, u.label)
print(Temperature(fahrenheit: 212).celsius)
print(Temperature(fahrenheit: 32).celsius)
print(Temperature(celsius: 36.6).celsius)
print(Clamped(5).value, Clamped(50).value, Clamped(50, limit: 100).value)
