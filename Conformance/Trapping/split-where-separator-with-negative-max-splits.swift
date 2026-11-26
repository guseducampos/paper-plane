let text = "a b c"
print(text.split(maxSplits: 1, whereSeparator: { $0 == " " }))
let limit = text.count - 6
print(text.split(maxSplits: limit, whereSeparator: { $0 == " " }))
