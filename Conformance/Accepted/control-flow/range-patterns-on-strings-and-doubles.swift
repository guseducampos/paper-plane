func kind(of key: String) -> String {
    switch key {
    case "0"..."9", ".":
        return "digit"
    case "a"..<"n":
        return "early letter"
    case "n"..."z":
        return "late letter"
    case "A"..."Z":
        return "capital"
    default:
        return "other"
    }
}

func band(of value: Double) -> String {
    switch value {
    case -1e9..<0:
        return "negative"
    case 0..<0.5:
        return "low"
    case 0.5...1.0:
        return "high"
    default:
        return "over"
    }
}

for key in ["5", ".", "c", "n", "m", "Q", "10", "é", "+", ""] {
    print(key, kind(of: key))
}
for value in [-1.0, 0, 0.25, 0.5, 1.0, 1.5] {
    print(value, band(of: value))
}
if case "b"..."d" = "c" {
    print("matched with if case")
}
