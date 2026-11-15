struct Money {
    let cents: Int

    static func + (lhs: Money, rhs: Money) -> Money {
        Money(cents: lhs.cents + rhs.cents)
    }
}

print((Money(cents: 1) + Money(cents: 2)).cents)
