enum Token {
    case number(Int)
    case plus
    case minus
    case times
}
func evaluate(_ tokens: [Token]) -> Int {
    var result = 0
    var pending = Token.plus
    for token in tokens {
        switch token {
        case .number(let value):
            switch pending {
            case .plus: result += value
            case .minus: result -= value
            case .times: result *= value
            case .number: result = value
            }
        default:
            pending = token
        }
    }
    return result
}
print(evaluate([.number(5), .plus, .number(3), .times, .number(4), .minus, .number(2)]))
print(evaluate([]))
let maybeToken: Token? = .number(9)
let noToken: Token? = nil
func value(_ token: Token?) -> Int {
    if let token = token {
        switch token {
        case .number(let n):
            return n
        default:
            return -1
        }
    }
    return -2
}
print(value(maybeToken), value(noToken), value(.plus))
var stack: [Token] = []
stack.append(.number(1))
stack.append(.plus)
stack.append(.number(2))
print(stack.count)
if let last = stack.last {
    switch last {
    case .number(let n):
        print("last number", n)
    default:
        print("last is not a number")
    }
}
let tokens: [Token?] = [.plus, nil, .number(3)]
var seen = 0
for token in tokens {
    if let _ = token {
        seen += 1
    }
}
print(seen)
