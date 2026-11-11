struct S { var count: Int }
let s: S? = S(count: 3)
let n = 3
if case s?.count = n {
    print(1)
}
