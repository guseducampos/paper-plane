enum BankError: Error {
    case insufficient(needed: Int)
    case frozen
}

struct Account {
    var balance: Int
    var isFrozen = false

    init(opening: Int) throws {
        guard opening >= 0 else {
            throw BankError.insufficient(needed: -opening)
        }
        balance = opening
    }

    mutating func withdraw(_ amount: Int) throws {
        if isFrozen { throw BankError.frozen }
        balance -= amount
        if balance < 0 {
            let needed = -balance
            balance += amount
            throw BankError.insufficient(needed: needed)
        }
    }

    func preview(_ amount: Int) throws -> Int {
        var copy = self
        try copy.withdraw(amount)
        return copy.balance
    }
}

do {
    _ = try Account(opening: -5)
} catch {
    print(error)
}
var account = try Account(opening: 10)
print(try account.preview(4), account.balance)
do {
    try account.withdraw(3)
    print(account.balance)
    try account.withdraw(30)
    print("unreachable")
} catch BankError.insufficient(let needed) {
    print("needs", needed, "has", account.balance)
}
account.isFrozen = true
do {
    try account.withdraw(1)
} catch BankError.frozen {
    print("frozen")
} catch {
    print("other")
}
var accounts = [try Account(opening: 1), try Account(opening: 2)]
do {
    try accounts[1].withdraw(5)
} catch {
    print(error, accounts[1].balance)
}
