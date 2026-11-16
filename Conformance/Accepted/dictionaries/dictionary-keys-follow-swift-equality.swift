var byNumber: [Double: String] = [0.0: "zero"]
byNumber[-0.0] = "negative zero"
print(byNumber.count, byNumber[0.0] ?? "")

var odd: [Double: Int] = [:]
odd[Double.nan] = 1
odd[Double.nan] = 2
print(odd.count, odd[Double.nan] == nil)

let composed = "\u{E9}"
let decomposed = "e\u{301}"
var accents: [String: Int] = [composed: 1]
accents[decomposed, default: 0] += 10
print(accents.count, accents[composed] ?? 0, accents[decomposed] ?? 0)

let keysAndValues = ["b": 2, "a": 1, "c": 3]
print(Array(keysAndValues.keys) == keysAndValues.map { $0.key }, Array(keysAndValues.values) == keysAndValues.map { $0.value })
