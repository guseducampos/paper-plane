let conjunct = Character("क्ष")
let keycap: Character = "1\u{FE0F}\u{20E3}"
let jamo: Character = "\u{1100}\u{1161}\u{11A8}"
print("क्ष".count, "क्षत्रिय".count, keycap.isNumber, keycap.isASCII, jamo == "각", [conjunct, keycap, jamo].count)
for character in "क्ष1\u{FE0F}\u{20E3}\u{1100}\u{1161}\u{11A8}" {
    print([character], character.isLetter, character.isNumber)
}
