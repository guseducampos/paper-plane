extension Int {
    var isEven: Bool { self % 2 == 0 }
    var squared: Int { self * self }
    var doubledSquare: Int { squared * 2 }
    func times(_ other: Int) -> Int { self * other }
    func clamped(low: Int, high: Int) -> Int {
        if self < low { return low }
        if self > high { return high }
        return self
    }
    static let answer = 42
    static var unit: Int { 1 }
    static func parsed(_ text: String) -> Int { Int(text) ?? Self.answer }
}

extension Double {
    var half: Double { self / 2 }
    func roundedTo(hundredths: Bool) -> Double {
        hundredths ? (self * 100).rounded() / 100 : rounded()
    }
    static let tau = 6.28
}

extension String {
    var shout: String { uppercased() + "!" }
    func repeated(_ count: Int) -> String {
        var result = ""
        for _ in 0..<count { result += self }
        return result
    }
    var wordCount: Int { split(separator: " ").count }
    static let placeholder = "none"
}

extension Bool {
    var word: String { self ? "yes" : "no" }
}

let number = 7
print(number.isEven, 4.isEven, number.squared, number.doubledSquare)
print(3.times(4), 15.clamped(low: 0, high: 10), (-3).clamped(low: 0, high: 10))
print(Int.answer, Int.unit, Int.parsed("12"), Int.parsed("x"))
let values = [1, 2, 3, 4].filter { $0.isEven }
print(values, [1, 2, 3].map { $0.squared })
print(2.5.half, 3.14159.roundedTo(hundredths: true), 2.6.roundedTo(hundredths: false), Double.tau)
print("hey".shout, "ab".repeated(3), "one two three".wordCount, String.placeholder)
print(true.word, (1 > 2).word)
let fallback: Int = .answer
print(fallback)
