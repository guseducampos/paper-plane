let empty = ""
let word = "Swift"
let sentence = "The quick brown fox"
print(empty.count, word.count, sentence.count)
print(empty.isEmpty, word.isEmpty, " ".isEmpty)
print(word.uppercased(), word.lowercased())
print(sentence.uppercased())
print(sentence.lowercased())
print("MiXeD 123 !?".uppercased())
print("MiXeD 123 !?".lowercased())
print("straße".uppercased())
print("ÀÉÎ".lowercased())
print("ǆ".uppercased())
print(empty.uppercased().isEmpty)
print(word.uppercased().lowercased() == word.lowercased())
print(word.uppercased() == word)
print(word.lowercased().count == word.count)
var total = 0
for text in ["a", "bb", "ccc", ""] {
    total += text.count
}
print(total)
let longString = "0123456789" + "0123456789" + "0123456789"
print(longString.count)
