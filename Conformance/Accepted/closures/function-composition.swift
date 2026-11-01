func compose(_ f: @escaping (Int) -> Int, _ g: @escaping (Int) -> Int) -> (Int) -> Int {
    return { x in g(f(x)) }
}
func curry(_ f: @escaping (Int, Int) -> Int) -> (Int) -> (Int) -> Int {
    return { a in { b in f(a, b) } }
}
func repeated(_ f: @escaping (Int) -> Int, times: Int) -> (Int) -> Int {
    return { start in
        var value = start
        var i = 0
        while i < times {
            value = f(value)
            i += 1
        }
        return value
    }
}
func twice(_ f: @escaping (Int) -> Int) -> (Int) -> Int {
    return { f(f($0)) }
}
let doubleIt = { (x: Int) in x * 2 }
let addThree = { (x: Int) in x + 3 }
let doubleThenAdd = compose(doubleIt, addThree)
let addThenDouble = compose(addThree, doubleIt)
print(doubleThenAdd(5), addThenDouble(5))
let curriedAdd = curry { $0 + $1 }
let addTen = curriedAdd(10)
print(addTen(5), curriedAdd(1)(2))
print(repeated(doubleIt, times: 10)(1))
print(twice(twice(addThree))(0))
print(compose(compose(doubleIt, doubleIt), doubleIt)(1))
