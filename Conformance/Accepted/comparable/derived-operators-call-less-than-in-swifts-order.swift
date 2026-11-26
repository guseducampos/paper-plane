struct Noisy: Comparable {
    let value: Int

    static func < (lhs: Noisy, rhs: Noisy) -> Bool {
        print("less", lhs.value, rhs.value)
        return lhs.value < rhs.value
    }
}

func make(_ value: Int) -> Noisy {
    print("make", value)
    return Noisy(value: value)
}

print(make(1) < make(2))
print(make(1) > make(2))
print(make(1) <= make(2))
print(make(1) >= make(2))
print(min(make(3), make(4)).value)
print(max(make(3), make(4)).value)
print([Noisy(value: 5), Noisy(value: 2), Noisy(value: 7)].min()?.value ?? 0)
print([Noisy(value: 5), Noisy(value: 2), Noisy(value: 7)].max()?.value ?? 0)
var total = 0
for index in 0..<3 {
    if Noisy(value: index) < Noisy(value: 1) {
        total += 1
    }
}
print(total)
