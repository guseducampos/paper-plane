enum Box {
    case one(Int)
}

switch Box.one(1) {
case .one(var n):
    n += 1
    print(n)
}
