func classify(_ key: Character, from low: Character, to high: Character) -> Bool {
    switch key {
    case low...high:
        return true
    default:
        return false
    }
}

print(classify("é", from: "e\u{301}", to: "ê"))
print("next pattern has reversed bounds")
print(classify("b", from: "z", to: "a"))
