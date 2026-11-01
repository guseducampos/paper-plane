struct P {
    var x: Int
    func sum(_ y: Int) -> Int { x + y }
}
var o: P? = P(x: 1)
var items: [Int] = [1]
let r = { o?.x ?? 0 }
print(o?.sum(items.removeLast() + r()) ?? 0)
o = nil
