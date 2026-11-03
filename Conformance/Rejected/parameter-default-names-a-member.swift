func seed() -> Int { 1 }

struct Item {
    func seed() -> Int { 2 }
    func value(_ x: Int = seed()) -> Int { x }
}

print(Item().value())
