func apply(_ body: () -> Void) {
    body()
}

func twice(_ step: () -> Void) {
    apply { step() }
    apply {
        apply { step() }
    }
}

func wrapped(_ action: (() -> Void)) {
    action()
    apply(action)
}

func mapped(_ values: [Int], _ transform: (Int) -> Int) -> [Int] {
    values.map { transform($0) }
}

func later(_ make: @escaping () -> Int) -> () -> Int {
    { make() + 1 }
}

var count = 0
twice { count += 1 }
wrapped { count += 10 }
print(count)
print(mapped([1, 2, 3]) { $0 * 3 })
print(later { 41 }())
