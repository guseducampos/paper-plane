func total() -> Int { 1 }

struct Cart {
    func total() -> Int { 2 }
    static func describe() -> Int { total() }
}
print(Cart.describe())
