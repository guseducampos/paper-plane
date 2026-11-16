var zeros: Set<Double> = [0.0]
print(zeros.insert(-0.0).inserted, zeros.count, zeros.contains(-0.0))
print(Set([-0.0, 0.0]).count)

var odd = Set<Double>()
odd.insert(Double.nan)
odd.insert(Double.nan)
print(odd.count, odd.contains(Double.nan))
print(Set([Double.nan, 1, 1]).count)

let composed = "\u{E9}"
let decomposed = "e\u{301}"
var accents: Set<String> = [composed]
print(accents.insert(decomposed).inserted, accents.count, accents.contains(decomposed))
print(Set([composed, decomposed]).count)

let mixed = Set([1.5, 1.5, 2.0])
print(mixed.count, mixed.sorted())
