let someInt: Int? = 1
let noInt: Int? = nil
let someString: String? = "hi"
let someDouble: Double? = 1.5
let wholeDouble: Double? = 2
let someBool: Bool? = true
let someArray: [Int]? = [1, 2]
let emptyArray: [Int]? = []
let arrayOfOptionals: [Int?] = [1, nil]
let optionalArrayOfOptionals: [String?]? = ["a", nil]
let emptyString: String? = ""
print(someInt)
print(noInt)
print(someString)
print(someDouble)
print(wholeDouble)
print(someBool)
print(someArray)
print(emptyArray)
print(arrayOfOptionals)
print(optionalArrayOfOptionals)
print(emptyString)
print("\(someInt) \(noInt) \(someString) \(someDouble)")
print("\(someBool) \(someArray) \(arrayOfOptionals)")
print(someInt, noInt, someString)
let plain = someInt!
print(plain, someString!, someDouble!)
print("\(someInt!) and \(someString ?? "none") and \(noInt ?? 0)")
