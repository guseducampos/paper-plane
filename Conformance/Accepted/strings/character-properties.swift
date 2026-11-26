let samples: [Character] = [
    "a", "Z", "é", "e\u{301}", "5", "٣", "½", "Ⅻ", " ", "\t", "\n", "\r\n", "!", "¿", "+", "$", "€", "π", "F", "f", "g",
    "👍🏽", "🇧🇷", "👨‍👩‍👧‍👦", "ß", "ǅ", "_", "\u{00A0}", "\u{2028}", "Å", "ﬁ", "७", "©", "∑", "𝟘",
]
for (index, character) in samples.enumerated() {
    let flags = [
        character.isLetter, character.isNumber, character.isWholeNumber, character.isWhitespace, character.isNewline,
        character.isPunctuation, character.isSymbol, character.isMathSymbol, character.isCurrencySymbol,
        character.isUppercase, character.isLowercase, character.isCased, character.isHexDigit, character.isASCII,
    ]
    let bits = flags.map { $0 ? "1" : "0" }.joined()
    let ascii = character.asciiValue == nil ? "-" : String(Int(character.asciiValue ?? 0))
    print(index, [character], bits, character.wholeNumberValue ?? -1, character.hexDigitValue ?? -1, ascii, [character.uppercased(), character.lowercased()])
}

let word = "Hello, World 2024!"
print(word.filter { $0.isUppercase }, word.filter { $0.isLetter }.count, word.filter { $0.isNumber }, word.filter { $0.isPunctuation })
print(word.compactMap { $0.wholeNumberValue }.reduce(0, +))
print(word.map { $0.isLetter ? $0.uppercased() : "." }.joined())
let code = "1F"
print(code.allSatisfy { $0.isHexDigit }, code.compactMap { $0.hexDigitValue })
var total = 0
for character in "azAZ09" {
    if character.asciiValue != nil {
        total += Int(character.asciiValue!)
    }
}
print(total)
let letter: Character = "q"
let base: Character = "a"
print(Int(letter.asciiValue!) - Int(base.asciiValue!), letter.isLetter && letter.isLowercase, Double(letter.asciiValue!), Double("é".first!.asciiValue ?? 255))
let shifted = "abc".map { character -> String in
    let value = Int(character.asciiValue ?? 0)
    return String(value + 1)
}
print(shifted)
let missing: Character = "é"
print(Int(base.asciiValue ?? 0x41), Int(missing.asciiValue ?? 0x41), Int(missing.asciiValue ?? 0b1), Int(missing.asciiValue ?? 2_5), Int(missing.asciiValue ?? 0o17))
