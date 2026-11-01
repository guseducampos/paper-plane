struct Counter {
    var n = 0
    mutating func bump() {
        n += 1
    }
}
struct Inner {
    var c: Counter? = Counter()
    var list = [Counter()]
    var v = 0
}
struct Outer {
    var i: Inner? = Inner()
}
func run() {
    var a: Outer? = Outer()
    a!.i?.c?.bump()
    a?.i!.c!.bump()
    a?.i?.list[0].bump()
    a?.i?.v = 4
    a?.i?.v += 3
    print(a!.i!.c!.n, a!.i!.list[0].n, a!.i!.v)
    var arr: [Inner?] = [Inner()]
    arr[0]?.c?.bump()
    arr[0]?.list[0].bump()
    print(arr[0]!.c!.n, arr[0]!.list[0].n)
    var boxed: Inner? = Inner()
    let f = {
        boxed?.c?.bump()
        boxed?.v = 2
    }
    f()
    print(boxed!.c!.n, boxed!.v)
}
run()
