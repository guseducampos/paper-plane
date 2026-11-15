struct Outer {
    var count = 1

    struct Inner {
        func read() -> Int {
            count
        }
    }
}

print(Outer.Inner().read())
