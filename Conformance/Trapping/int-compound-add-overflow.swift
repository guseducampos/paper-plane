func accumulate(_ steps: Int) -> Int {
    var total = 4611686018427387904
    var i = 0
    while i < steps {
        total += 2305843009213693952
        print("total", total)
        i += 1
    }
    return total
}
print("start")
print(accumulate(5))
print("unreachable")
