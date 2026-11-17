indirect enum Nest<Value> {
    case leaf(Value)
    case deeper(Nest<[Value]>)
}

let nest: Nest<Int> = .leaf(1)
if case .leaf(let value) = nest {
    print(value)
}
