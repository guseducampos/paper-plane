func run() {
    var values: [Int]? = [1, 2]
    values?[0] = values!.count
    print(values ?? [])
}
run()
