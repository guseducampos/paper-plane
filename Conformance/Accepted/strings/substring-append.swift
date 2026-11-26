var counter = 7
var part: Substring = "ab"
part.append("c")
part.append(contentsOf: "de")
part += "f"
let accent: Character = "é"
part.append(accent)
part.append(contentsOf: "xyz".dropFirst())
print(part, counter, part.count)
counter += 1
var parts: [Substring] = ["a", "b"]
parts[1].append("👍🏽")
parts[0] += "e\u{301}"
print(parts, counter)
