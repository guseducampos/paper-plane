func run() {
    var arr: [Int]? = []
    arr?.append(arr?.count ?? 0)
    print(arr ?? [])
}
run()
