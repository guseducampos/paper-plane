func classify(_ key: String, from low: String, to high: String) -> Bool {
    switch key {
    case low...high:
        return true
    default:
        return false
    }
}

print(classify("b", from: "a", to: "c"))
print("next pattern has reversed bounds")
print(classify("b", from: "z", to: "a"))
