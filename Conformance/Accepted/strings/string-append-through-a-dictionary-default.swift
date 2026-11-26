func key() -> String { print("key"); return "k" }
func fallback() -> String { print("default"); return "" }
func piece() -> String { print("piece"); return "x" }
func index() -> Int { print("index"); return 0 }
var words: [String: String] = [:]
words[key(), default: fallback()].append(piece())
print(words["k"] ?? "-", words.count)
words[key(), default: fallback()].append(contentsOf: piece())
print(words["k"] ?? "-", words.count)
words["j"] = "j"
words["k", default: ""].append(words["j"] ?? "")
print(words["k"] ?? "-", words["j"] ?? "-")
var parts: [String: Substring] = [:]
parts[key(), default: "s"] += piece()
print(parts["k"] ?? "-")
var names = ["a"]
names[index()].append(piece())
print(names)
