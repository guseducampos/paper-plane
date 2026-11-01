struct Holder {
    var action: (Int) -> Int = { $0 + 1 }
    mutating func replace() -> Int {
        action = { $0 + 100 }
        return 0
    }
}
func run() {
    var holder = Holder()
    print(holder.action(holder.replace()))
    print(holder.action(1))
}
run()
