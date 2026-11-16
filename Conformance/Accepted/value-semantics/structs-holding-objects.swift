final class Account {
    var balance = 0
    var history: [Int] = []
}

struct Wallet {
    var owner: String
    var account: Account
    var cash = 0

    mutating func spend(_ amount: Int) {
        cash -= amount
        account.balance -= amount
    }
}

let shared = Account()
var first = Wallet(owner: "a", account: shared)
var second = first
second.owner = "b"
second.cash = 10
second.spend(3)
print(first.owner, first.cash, first.account.balance)
print(second.owner, second.cash, second.account.balance)
print(first.account === second.account)

second.account = Account()
second.account.balance = 100
print(first.account.balance, second.account.balance, shared.balance)

var wallets = [first, second]
wallets[0].account.history.append(1)
wallets[1].spend(1)
print(shared.history, wallets[1].account.balance, second.account.balance)

func drain(_ wallet: Wallet) {
    wallet.account.balance = 0
}
drain(first)
print(shared.balance)

var copies = Array(repeating: Account(), count: 3)
copies[0].balance = 7
print(copies.map(\.balance))
