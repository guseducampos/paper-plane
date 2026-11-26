let text = "a--b--c"
print(text.split(separator: "--", maxSplits: 1))
let limit = text.count - 8
print(text.split(separator: "--", maxSplits: limit))
