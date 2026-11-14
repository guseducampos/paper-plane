func run() {
    var names = ["a", "b", "c"]
    names.removeAll { $0 == "b" || names.count > 5 }
    print(names)
}
run()
