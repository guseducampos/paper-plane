protocol Account {
    var owner: String { get }
    var balance: Int { get set }
    func summary() -> String
}

extension Account {
    func summary() -> String { "\(owner): \(balance)" }
}

final class Savings: Account {
    let owner: String
    var balance: Int

    init(owner: String, balance: Int) {
        self.owner = owner
        self.balance = balance
    }
}

let savings = Savings(owner: "ann", balance: 10)
let accounts: [any Account] = [savings]
savings.balance = 25
print(accounts[0].owner, accounts[0].balance, accounts[0].summary())
