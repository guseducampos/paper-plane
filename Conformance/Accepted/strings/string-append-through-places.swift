struct Counter {
    var calls = 0

    mutating func next() -> Int {
        calls += 1
        return 1
    }
}

var counter = Counter()
var names = ["a", "b"]
names[counter.next()].append("x")
names[counter.next()].append(contentsOf: "yz")
names[counter.next()] += "!"
names[counter.next()].append(Character("é"))
print(names, counter.calls)
let a = "swift".dropFirst() + "!"
let b: Substring = a
print(b)
let kept: Substring = "a1b2".dropFirst().filter { $0.isLetter }
print(kept)
