enum Outer {
    enum Inner {
        case first
        case second(Int)
    }
}

let values: [Outer.Inner] = [.first, .second(4)]
for value in values {
    switch value {
    case Outer.Inner.first:
        print("first")
    case Outer.Inner.second(let number):
        print("second", number)
    }
}
if case Outer.Inner.second(let number) = values[1] {
    print("matched", number)
}
