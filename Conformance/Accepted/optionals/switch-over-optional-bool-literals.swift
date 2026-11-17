func describe(_ b: Bool?) {
    switch b {
    case true: print(1)
    case false: print(2)
    case nil: print(3)
    }
}
describe(true)
describe(false)
describe(nil)
func rank(_ value: Int?) -> String {
    switch value {
    case 1: return "one"
    case 2?: return "two"
    case nil: return "none"
    case .some(let other): return "other \(other)"
    }
}
print(rank(1), rank(2), rank(nil), rank(7))
let word: String? = "b"
switch word {
case "a": print("a")
case "b": print("b")
default: print("neither")
}
let flags: [Bool?] = [true, nil, false]
for flag in flags {
    if case true = flag {
        print("on")
    } else {
        print("not on")
    }
}
