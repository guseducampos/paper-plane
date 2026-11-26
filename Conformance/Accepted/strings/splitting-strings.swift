let line = "a,b,,c,"
print(line.split(separator: ","))
print(line.split(separator: ",", maxSplits: 1))
print(line.split(separator: ",", omittingEmptySubsequences: false))
print(line.split(separator: ",", maxSplits: 2, omittingEmptySubsequences: false))
print(line.split(separator: ",", maxSplits: 0), line.split(separator: ",", maxSplits: 0, omittingEmptySubsequences: false))
print(",,a".split(separator: ",", maxSplits: 1), ",,a".split(separator: ",", maxSplits: 1, omittingEmptySubsequences: false))
print("".split(separator: ","), "".split(separator: ",", omittingEmptySubsequences: false), "".split(separator: ",", maxSplits: 0))
let comma: Character = ","
print(line.split(separator: comma, maxSplits: 1), line.split(separator: comma, omittingEmptySubsequences: false).count)
print("e\u{301}xe\u{301}yéz".split(separator: "é"), "👍🏽a👍🏽b👍".split(separator: "👍🏽"))
print("ab--cd----ef".split(separator: "--"), "ab--cd----ef".split(separator: "--", maxSplits: 1))
print("ab--cd----ef".split(separator: "--", omittingEmptySubsequences: false))
print("one  two\tthree\nfour".split(whereSeparator: { $0.isWhitespace }))
print("one  two".split(omittingEmptySubsequences: false, whereSeparator: { $0 == " " }))
print("x--y-z".split(maxSplits: 1, whereSeparator: { $0 == "-" }), "x--y-z".split(maxSplits: 2, omittingEmptySubsequences: false, whereSeparator: { $0 == "-" }))
print("a1b22c".split { $0.isNumber }, "".split { $0 == " " }, "  ".split(omittingEmptySubsequences: false) { $0 == " " })
print("a1b22c".split(whereSeparator: \.isNumber), "Ab1 c".filter(\.isLetter), "a1".map(\.isLetter), "a b".allSatisfy(\.isLetter))
var calls = 0
let limited = "a b c d".split(maxSplits: 1, whereSeparator: { character in
    calls += 1
    return character == " "
})
print(limited, calls)
let fields = "name=Ada;role=Engineer".split(separator: ";").map { $0.split(separator: "=", maxSplits: 1) }
for field in fields {
    print(field.first ?? "-", field.last ?? "-")
}
print("--a----b--".split(separator: "--", maxSplits: 0), "--a----b--".split(separator: "--", maxSplits: 0, omittingEmptySubsequences: false))
print("--a----b--".split(separator: "--", omittingEmptySubsequences: false), "--a----b--".split(separator: "--", maxSplits: 2, omittingEmptySubsequences: false), "----".split(separator: "--"))
