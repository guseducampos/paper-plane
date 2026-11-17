var items = [0, 0]
func makeChange() -> (inout Int) -> Void {
    print("callee")
    return { $0 += 1 }
}
func index() -> Int {
    print("index")
    return 0
}
makeChange()(&items[index()])
print(items)
