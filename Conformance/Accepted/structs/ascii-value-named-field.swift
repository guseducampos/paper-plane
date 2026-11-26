struct Code {
    var asciiValue: Int?
}
let code = Code(asciiValue: nil)
print(Int(code.asciiValue ?? 300))
