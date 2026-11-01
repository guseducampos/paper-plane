struct Bank {
    var increment: () -> Void
    var read: () -> Int
}
func makeBank() -> Bank {
    var balance = 0
    return Bank(increment: { balance += 5 }, read: { balance })
}
let bankA = makeBank()
let bankB = makeBank()
print(bankA.read(), bankB.read())
bankA.increment()
bankA.increment()
bankB.increment()
print(bankA.read(), bankB.read())
let alias = bankA
alias.increment()
print(bankA.read(), alias.read(), bankB.read())
