struct Initial: Equatable, Hashable {
    let letter: Character
    var fallback: Character?
}

let plain: Character = "a"
let composed: Character = "é"
let decomposed: Character = "e\u{301}"
let thumbs: Character = "👍🏽"
let flag: Character = "🇧🇷"
let family: Character = "👨‍👩‍👧‍👦"
let made = Character("z")
let accented = Character("e\u{301}")
print(plain, composed, decomposed, thumbs, flag, family, made, accented)
print(composed == decomposed, composed != decomposed, accented == composed)
print(plain < made, made < plain, composed < thumbs, decomposed < composed, plain <= "a", flag > family)
print("[\(family)] [\(decomposed)] [\(thumbs)]")
print(String(flag) + String(thumbs), String(decomposed).count, String(family).count)

let letters: [Character] = ["x", "e\u{301}", "👨‍👩‍👧‍👦", "A"]
print(letters, letters.count)
print(letters.contains(composed), letters.contains("🇧🇷"), letters.firstIndex(of: "é") ?? -1)
print(letters.sorted(), letters.max() ?? "-", letters.min() ?? "-")
print(letters.map { String($0) }.joined(separator: "|"))

let maybe: Character? = letters.first
let none: Character? = nil
print(maybe, none == nil, maybe == "x", none ?? "?")
if let first = maybe {
    print("first", first)
}

let initial = Initial(letter: "Q", fallback: nil)
let other = Initial(letter: "Q", fallback: "e\u{301}")
print(initial == Initial(letter: "Q", fallback: nil), initial == other, other == Initial(letter: "Q", fallback: "é"))
print(initial, other)
print(initial.letter, other.fallback ?? "-")
let people: Set<Initial> = [initial, other, Initial(letter: "Q", fallback: "é")]
print(people.count)

var unique: Set<Character> = ["a", "b", "a", "é", "e\u{301}"]
unique.insert("c")
unique.insert("👍🏽")
print(unique.count, unique.contains("e\u{301}"), unique.contains("👍"), unique.sorted())

var counts: [Character: Int] = [:]
for letter in "banana👍🏽👍🏽e\u{301}é" {
    counts[letter, default: 0] += 1
}
print(counts.keys.sorted(), counts["a"] ?? 0, counts["n"] ?? 0, counts["👍🏽"] ?? 0, counts["é"] ?? 0)

func describe(_ letter: Character) -> String {
    "<\(letter)>"
}

func firstOrDot(_ text: String) -> Character {
    text.first ?? "."
}

print(describe("k"), describe(family), firstOrDot(""), firstOrDot("🇧🇷x"))
var current: Character = "m"
current = "n"
print(current, String(current) == "n")
