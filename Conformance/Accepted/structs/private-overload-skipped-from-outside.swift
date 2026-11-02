struct P {
    private func f(_ a: Int) -> Int { 1 }
    func f(_ a: Double) -> Int { 2 }
}
print(P().f(1))
