struct Token {
    let text: Substring
    let isWord: Bool
}

let sentence = "Hé👍🏽llo wörld 🇧🇷"
let head: Substring = sentence.prefix(4)
let words: [Substring] = sentence.split(separator: " ")
let maybe: Substring? = words.last
print(head, head.count, words, maybe ?? "-")
let literal: Substring = "literal"
print(literal, literal == "literal", literal.uppercased(), String(literal) + "!")
let tokens = words.map { Token(text: $0, isWord: $0.allSatisfy { $0.isLetter }) }
for token in tokens {
    print(token.text, token.isWord, token.text.count, String(token.text.reversed()))
}
func shout(_ part: Substring) -> String {
    part.uppercased() + "!"
}
print(shout(sentence.dropFirst(6)), shout("x"))
for character in sentence.dropFirst(2).prefix(5) {
    print(character)
}
print(Array(head), head.map { $0.isLetter }, head.filter { $0 != "👍🏽" }, head.contains("👍🏽"))
print(head.first ?? "-", head.last ?? "-", head.dropFirst().first ?? "-", head.prefix(while: { $0 != "👍🏽" }))
var seen: Set<Substring> = Set(words)
seen.insert("wörld")
var lengths: [Substring: Int] = [:]
for word in words {
    lengths[word] = word.count
}
print(seen.count, seen.contains("🇧🇷"), lengths["wörld"] ?? 0, lengths.keys.sorted())
