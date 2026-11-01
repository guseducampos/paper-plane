func makeCounter(start: Int, step: Int) -> () -> Int {
    var current = start
    return {
        current += step
        return current
    }
}
func makeAdder(_ amount: Int) -> (Int) -> Int {
    return { value in value + amount }
}
func makeGreeter(_ greeting: String) -> (String) -> String {
    let punctuation = "!"
    return { name in greeting + ", " + name + punctuation }
}
let byOne = makeCounter(start: 0, step: 1)
let byTen = makeCounter(start: 100, step: 10)
print(byOne(), byOne(), byTen(), byOne(), byTen())
let addFive = makeAdder(5)
let addHundred = makeAdder(100)
print(addFive(1), addHundred(1), addFive(addHundred(0)))
let hello = makeGreeter("hello")
let hi = makeGreeter("hi")
print(hello("ann"), hi("bob"))
func makeCounterPair() -> [() -> Int] {
    var shared = 0
    let up = { () -> Int in
        shared += 1
        return shared
    }
    let down = { () -> Int in
        shared -= 1
        return shared
    }
    return [up, up, down, up]
}
var pairResults = ""
for f in makeCounterPair() {
    pairResults += "\(f()) "
}
print(pairResults)
