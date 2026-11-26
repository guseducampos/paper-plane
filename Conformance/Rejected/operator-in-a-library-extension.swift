extension Double {
    static func == (lhs: Double, rhs: Double) -> Bool { abs(lhs - rhs) < 0.001 }
}
struct P: Equatable { var x: Double }
print(0.1 + 0.2 == 0.3, P(x: 0.1 + 0.2) == P(x: 0.3))
