let inputs = [
    "42", " 1", "1 ", "+5", "-0", "-17", "0x10", "1e3", "1E-2", "", "+", "-", "9223372036854775807",
    "9223372036854775808", "-9223372036854775808", "-9223372036854775809", "abc", "3.5", ".5", "5.", "inf",
    "-infinity", "nan", "NaN", "1_000", "٣", "0b101", "00012", "1e400", "1e-400", "0x1p3",
]
for text in inputs {
    print("[\(text)]", Int(text), Double(text))
}
let amount = "12.5"
if let value = Double(amount) {
    print("value", value * 2)
}
let count = Int("x") ?? 0
let total = (Int("7") ?? 0) + count
print(total)
func increment(_ text: String) -> Int {
    guard let parsed = Int(text) else { return 0 }
    return parsed + 1
}
print(increment("123"), increment("1.5"))
func parse(_ text: String) -> Double {
    guard let value = Double(text) else { return -1 }
    return value
}
print(parse("2.25"), parse("two"))
let fromSubstring = Int("a42b".dropFirst().dropLast())
print(fromSubstring)
