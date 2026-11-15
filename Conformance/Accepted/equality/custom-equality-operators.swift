struct Version: Equatable {
    var major: Int
    var minor: Int
    var note: String

    static func == (lhs: Version, rhs: Version) -> Bool {
        print("compare \(lhs.major).\(lhs.minor) with \(rhs.major).\(rhs.minor)")
        return lhs.major == rhs.major && lhs.minor == rhs.minor
    }
}

struct Release: Equatable {
    var name: String
    var version: Version
    var count: Int
}

struct Loose {
    var value: Int

    static func == (lhs: Loose, rhs: Loose) -> Bool {
        lhs.value % 10 == rhs.value % 10
    }
}

struct Picky: Equatable {
    var value: Int

    static func != (lhs: Picky, rhs: Picky) -> Bool {
        print("custom !=")
        return lhs.value != rhs.value
    }
}

let a = Version(major: 1, minor: 2, note: "first")
let b = Version(major: 1, minor: 2, note: "second")
print(a == b, a != b)
let r1 = Release(name: "x", version: a, count: 1)
let r2 = Release(name: "x", version: b, count: 2)
let r3 = Release(name: "y", version: b, count: 1)
print(r1 == r2)
print(r1 == r3)
print([a].contains(b))
print([a, b].firstIndex(of: Version(major: 9, minor: 9, note: "")) ?? -1)
let maybe: Version? = a
print(maybe == b)
print(Loose(value: 13) == Loose(value: 3), Loose(value: 1) == Loose(value: 2))
print(Picky(value: 1) != Picky(value: 1), Picky(value: 1) == Picky(value: 2))

struct Handler: Equatable {
    let name: String
    let action: () -> Int

    static func == (lhs: Handler, rhs: Handler) -> Bool {
        lhs.name == rhs.name
    }
}

let first = Handler(name: "tap") { 1 }
let second = Handler(name: "tap") { 2 }
print(first == second, [first].contains(second), first.action() + second.action())
