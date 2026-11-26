let text = "hello world"
let counts = text.reduce(into: [:]) { counts, c in counts[c, default: 0] += 1 }
print(counts["l"] ?? 0, counts.count)
let grouped = Dictionary(grouping: text, by: { $0.isLetter })
print(grouped[true]?.count ?? 0)
var stack: [Character] = []
for c in "(a[b]c)" {
    switch c {
    case "(", "[": stack.append(c)
    case ")", "]": if !stack.isEmpty { stack.removeLast() }
    default: break
    }
}
print(stack.isEmpty)
let pairs = text.enumerated().filter { $0.offset % 2 == 0 }.map { $0.element }
print(String(pairs))
let maybe: String? = "abc"
print(maybe?.first?.isLetter ?? false, maybe?.count ?? 0)
var chars = Array("dcba")
chars.sort()
print(String(chars), chars.first == "a")
let optionalLetter: Character? = "a"
print(Int(optionalLetter?.asciiValue ?? 0), optionalLetter?.isLetter ?? false)
