struct Box<Value> {
    let value: Value
}

struct Pair<First, Second> {
    let first: First
    let second: Second
}

enum Slot<Value> {
    case filled(Value)
    case empty
}

let a: Box<[Int]> = Box(value: [1, 2])
let b: Box<Int?> = Box(value: 1)
let e: Pair<String, Double> = Pair(first: "x", second: 1.5)
let h: Box<[Int]?> = Box(value: nil)
let i: Pair<[[String]], Bool?> = Pair(first: [["p"]], second: true)
let j: Box<String> = Box(value: "plain")
print(a)
print(b)
print(e)
print(h)
print(i)
print(j)
print(String(describing: a))
print("\(b) and \(e)")
let s: Slot<[Int]> = .filled([1])
let t: Slot<Int?> = .empty
print(s, t)
