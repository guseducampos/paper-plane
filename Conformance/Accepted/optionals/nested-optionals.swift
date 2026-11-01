let inner: Int? = nil
let outerFromNil: Int?? = inner
let outerFromValue: Int?? = 5
let nothing: Int?? = nil
print(outerFromNil)
print(outerFromValue)
print(nothing)
print(outerFromNil == nil, nothing == nil)
if let unwrapped = outerFromNil {
    print("outer present, inner is", unwrapped)
}
if let unwrapped = nothing {
    print("unreachable", unwrapped)
} else {
    print("outer missing")
}
if let first = outerFromValue, let second = first {
    print("both", second)
}
if let first = outerFromNil, let second = first {
    print("unreachable", second)
} else {
    print("inner missing")
}
let list: [Int?] = [nil, 2]
print(list.first)
print(list.last)
let emptyList: [Int?] = []
print(emptyList.first)
if let head = list.first {
    print("head exists:", head)
}
if let head = emptyList.first {
    print("unreachable", head)
} else {
    print("no head")
}
let triple: Int??? = 1
print(triple)
let strings: [String?] = [nil]
print(strings.first)
print(strings.first ?? "default")
print((strings.first ?? nil) ?? "double default")
