struct Character {
    var name: String
    var isLetter: Bool { name.count == 1 }
}

struct Substring {
    let text: String
}

struct Glyph {
    var isNumber = true
    var wholeNumberValue: Int? = 4
    var count = 2
    var first = "f"

    func split(separator: String) -> [String] {
        ["split", separator]
    }

    func prefix(while limit: Int) -> Int {
        limit + 1
    }

    func filter(_ keep: Bool) -> String {
        keep ? "kept" : "dropped"
    }

    mutating func append(_ value: Int) {
        count += value
    }
}

let hero = Character(name: "x")
let piece = Substring(text: "piece")
var glyph = Glyph()
glyph.append(3)
print(hero.isLetter, hero.name, piece.text)
print(glyph.isNumber, glyph.wholeNumberValue ?? 0, glyph.count, glyph.first, glyph.split(separator: ","), glyph.prefix(while: 2), glyph.filter(true))
