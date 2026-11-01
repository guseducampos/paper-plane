func firstValue(_ values: [String]) -> String {
    return values[0]
}
print("reading")
print(firstValue(["a"]))
let nothing: [String] = []
print(firstValue(nothing))
print("unreachable")
