let plain = "hello"
let accented = "café"
let combining = "cafe\u{301}"
let emoji = "😀"
let family = "👨‍👩‍👧"
let flag = "🇧🇷"
let cjk = "日本語"
let mixed = "a😀b"
print(plain.count)
print(accented.count)
print(combining.count)
print(emoji.count)
print(family.count)
print(flag.count)
print(cjk.count)
print(mixed.count)
print(accented == combining)
print(accented + emoji)
print((plain + family).count)
print(cjk.uppercased())
