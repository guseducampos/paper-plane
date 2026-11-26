protocol Counter {
    var count: Int { get set }
}

struct Fixed: Counter {
    let count: Int
}
print(Fixed(count: 1).count)
