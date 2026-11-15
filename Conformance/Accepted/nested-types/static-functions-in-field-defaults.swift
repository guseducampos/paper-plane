func make() -> Int { 100 }

struct S {
    static func make() -> Int { 1 }
    var v = make()
}

struct Outer {
    static func make() -> Int { 2 }

    struct Inner {
        var v = make()
    }
}

print(S().v, Outer.Inner().v)
