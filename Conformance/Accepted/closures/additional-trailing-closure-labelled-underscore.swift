func both(_ first: () -> Void, _ second: () -> Void) {
    first()
    second()
}

func pick(_ value: Int, _ transform: (Int) -> Int, _ fallback: () -> Int) -> Int {
    value > 0 ? transform(value) : fallback()
}

both {
    print("first")
} _: {
    print("second")
}

print(pick(3) { $0 * 2 } _: { -1 })
print(pick(0) { $0 * 2 } _: { -1 })
