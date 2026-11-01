enum Reading {
    case value(Int?)
    case label(String?)
    case pair(Int?, Double?)
    case empty
}
func describe(_ reading: Reading) -> String {
    switch reading {
    case .value(let number):
        if let number = number {
            return "value \(number)"
        }
        return "value missing"
    case .label(let text):
        return "label \(text ?? "none")"
    case .pair(let first, let second):
        return "pair \(first ?? -1) \(second ?? -1.5)"
    case .empty:
        return "empty"
    }
}
let readings: [Reading] = [
    .value(3), .value(nil), .label("x"), .label(nil),
    .pair(1, 2), .pair(nil, 2), .pair(1, nil), .pair(nil, nil), .empty
]
for reading in readings {
    print(describe(reading))
}
func unwrapped(_ reading: Reading) -> Int {
    switch reading {
    case .value(let number):
        return number ?? 0
    default:
        return -1
    }
}
print(unwrapped(.value(8)), unwrapped(.value(nil)), unwrapped(.empty))
func optionalPayload(_ reading: Reading) -> Int? {
    switch reading {
    case .value(let number):
        return number
    default:
        return nil
    }
}
print(optionalPayload(.value(4)))
print(optionalPayload(.value(nil)))
print(optionalPayload(.empty))
