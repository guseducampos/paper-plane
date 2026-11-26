let text = "Héllo, e\u{301}👍🏽 🇧🇷👨‍👩‍👧‍👦 42!"
print(text.count, text.isEmpty, text.first ?? "-", text.last ?? "-")

var seen = 0
for character in text {
    seen += 1
    if character == "👍🏽" || character == "é" {
        print("found", character, "at", seen)
    }
}
print(seen)
for character in "abc" where character != "b" {
    print(character)
}
for (offset, character) in "x👨‍👩‍👧‍👦e\u{301}".enumerated() {
    print(offset, character)
}

let characters = Array(text)
print(characters.count, characters[1], characters[7], characters.last ?? "-")
print(String(characters) == text, String(characters.reversed()))
print(String(text.reversed()))
for character in "ab🇧🇷".reversed() {
    print(character)
}

print(text.map { String($0) }.count, text.map { $0 == " " ? "_" : String($0) }.joined())
print("a1b2🇧🇷3".compactMap { $0.wholeNumberValue })
print("abc".flatMap { [$0, $0] })
print(text.filter { $0 != " " })
print(text.filter { $0.isLetter }.count)
print(text.reduce(0) { total, character in total + String(character).count })
print(text.reduce("") { String($1) + $0 })
let accent: Character = "é"
print(text.contains(where: { $0 == "👍🏽" }), text.contains { $0.isNumber }, text.contains(accent), text.contains(Character("e\u{301}")))
print(text.allSatisfy { !$0.isNewline }, "123".allSatisfy { $0.isNumber }, "".allSatisfy { $0 == "x" })
print(text.first(where: { $0.isNumber }) ?? "-", text.first { $0.isPunctuation } ?? "-", "abc".first(where: { $0 == "z" }) == nil)
print("hello".sorted(), String("hello".sorted()), "e\u{301}a👍🏽".sorted())
print("hello".min() ?? "-", "hello".max() ?? "-", "".max() == nil)
print("hello".count(where: { $0 == "l" }))
"ab".forEach { print("each", $0) }
let shuffled = "abcd".shuffled()
print(shuffled.count, Set(shuffled) == Set("abcd"))
print("e\u{301}👍🏽x".randomElement() != nil, "".randomElement() == nil)

print(text.prefix(5), text.suffix(3), text.dropFirst(7), text.dropLast(4))
print(text.prefix(while: { $0 != "," }), "|\(text.drop(while: { $0 != "," }))|")
print("123abc".prefix(while: { $0.isNumber }), "123abc".drop(while: { $0.isNumber }), "abc".prefix(while: { $0 == "x" }).isEmpty)
let digits: Substring = "2024-11".prefix(while: { $0.isNumber })
print(digits, Int(digits) ?? 0)

let star: Character = "★"
print(String(repeating: star, count: 3), String(repeating: "👍🏽", count: 2), String(repeating: "ab", count: 2))
let pieces: [Character] = ["s", "w", "i", "f", "t"]
print(String(pieces), String(pieces.reversed()), String(pieces.filter { $0 != "i" }))

var built = ""
built.append("a")
built.append(star)
built.append("e\u{301}")
built.append(contentsOf: "xy")
built += "!"
built += String(star)
for character in "🇧🇷z" {
    built.append(character)
}
print(built, built.count)

let initials = "grace brewster murray hopper".split(separator: " ").compactMap { $0.first }
print(String(initials).uppercased())
let capitalized = "swift".prefix(1).uppercased() + "swift".dropFirst()
let capitalizedText: String = capitalized
let exclaimed: Substring = "swift".dropFirst() + "!"
let doubled: Substring = "swift".dropFirst(3) + "swift".dropLast(3)
print(capitalizedText, exclaimed, doubled, "x" + "yz".dropFirst())
let vowels: Set<Character> = ["a", "e", "i", "o", "u"]
print("education".filter { vowels.contains($0) }.count, Set("mississippi").count, Set("mississippi").sorted())
let letterArray: [Character] = "abc".filter { $0 != "b" }
print(letterArray)
var others: [Character] = ["z"]
others.append(contentsOf: "ab")
print(others)
let palindrome = "Never odd or even".lowercased().filter { $0 != " " }
print(palindrome == String(palindrome.reversed()))
print("123a".prefix { $0.isNumber }, "123a".drop { $0.isNumber }, "abc".prefix { $0 == "z" }.isEmpty)
