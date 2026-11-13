func run() {
    var values: [Int]? = [5, 2]
    func g(_ a: Int = values!.count) -> Int { a }
    values?[0] = g()
    print(values ?? [])
}
run()
