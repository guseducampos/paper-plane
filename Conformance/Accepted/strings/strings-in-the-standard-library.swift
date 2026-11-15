let email = "user@example.com"
print(email.contains("@"), email.contains("xyz"), "abc".contains(""), "".contains(""), "cafe\u{301}".contains("e"))
print("abc".contains("bc"), "café".contains("é"), "e\u{301}x".contains("é"))
let words = "a b  c".split(separator: " ")
print(words.count, words.map(String.init), words.map { String($0) })
print("a,b,,c".split(separator: ",").count, "a--b--c".split(separator: "--").map(String.init), "".split(separator: ",").count)
print(String("abcdef".prefix(3)), String("abcdef".suffix(2)), "\("abcdef".dropFirst(2))", String("abcdef".dropLast()))
print(String("ab".prefix(10)), String("ab".suffix(0)), String("ab".dropFirst(5)), String("ab".dropLast(5)).isEmpty)
let flag = "🇯🇵🇺🇸e\u{301}"
print(flag.count, String(flag.prefix(1)), String(flag.dropFirst()), String(flag.reversed()))
print("hello".first.map(String.init) ?? "-", String("hello".last!), "".first == nil, "".last.map(String.init) ?? "none")
let initial = "swift".first
print(initial == "s", initial != "t", "x".first == "x")
if let letter = "zebra".first {
    print(letter, "\(letter)", letter == "z", String(letter) + "!")
}
print(String(repeating: "ab", count: 3), String(repeating: "-", count: 0).isEmpty, String(String("abc".reversed())))
print("b" < "a", "apple" < "banana", "Z" < "a")
let maybe: Double? = 2.5
print(String(describing: 3), String(describing: [1, 2]), String(describing: "x"), String(describing: maybe))
let sub = "hello world".prefix(5)
print(sub, sub.count, sub.isEmpty, sub == "hello", "hello" == sub, sub.uppercased(), sub.hasPrefix("he"))
print("\(sub)!", [sub, "x".dropFirst()], String(sub) + "?")
