func seed() -> Int { 1 }

struct Item {
    var value = seed()
    func seed() -> Int { 2 }
}

print(Item().value)
