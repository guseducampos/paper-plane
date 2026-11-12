struct S { var values: [Int]? = [1, 2]; var n = 5 }
func run() {
    var o: S? = S()
    o!.values?[0] = o!.n
    print(o!.values ?? [])
}
run()
