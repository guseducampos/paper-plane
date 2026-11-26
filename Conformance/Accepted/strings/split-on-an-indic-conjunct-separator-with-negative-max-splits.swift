let text = "aक्षb"
let limit = text.count - 4
print(text.split(separator: "क्ष", maxSplits: 1))
print(text.split(separator: "क्ष", maxSplits: limit))
