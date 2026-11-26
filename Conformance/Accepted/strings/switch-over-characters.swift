func kind(_ character: Character) -> String {
    switch character {
    case "a", "e", "i", "o", "u":
        return "vowel"
    case "é", "👍🏽":
        return "special"
    case "0"..."9":
        return "digit"
    case "A"..."Z":
        return "upper"
    case "b"..<"z":
        return "lower"
    case " ", "\n":
        return "space"
    case let other where other.isPunctuation:
        return "punctuation"
    default:
        return "other"
    }
}

for character in "a7Qbz e\u{301}👍🏽!\n🇧🇷" {
    print([character], kind(character))
}

func score(_ word: String) -> Int {
    var total = 0
    for character in word.lowercased() {
        switch character {
        case "a", "e", "i", "o", "u", "l", "n", "s", "t", "r":
            total += 1
        case "d", "g":
            total += 2
        case "q", "z":
            total += 10
        default:
            total += 3
        }
    }
    return total
}
print(score("Quiz"), score("letters"), score(""))

let first: Character? = "hello".first
switch first {
case "h"?:
    print("starts with h")
case nil:
    print("empty")
default:
    print("other start")
}
switch "".first {
case "x":
    print("x")
case .none:
    print("none")
default:
    print("default")
}
let letter: Character = "m"
if case "a"..."m" = letter {
    print("first half")
}
if case "n"..."z" = letter {
    print("second half")
}
let mark: Character = "e\u{301}"
switch mark {
case "é":
    print("canonically equal")
default:
    print("different")
}
let grade: Character = "B"
let points = switch grade {
case "A": 4
case "B": 3
default: 0
}
print(points)
