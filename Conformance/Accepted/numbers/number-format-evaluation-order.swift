import SwiftUI

func value() -> Double {
    print("value")
    return 2.5
}

func code() -> String {
    print("code")
    return "EUR"
}

func lower() -> Int {
    print("lower")
    return 1
}

func upper() -> Int {
    print("upper")
    return 3
}

print(value().formatted(.currency(code: code()).precision(.fractionLength(lower()...upper()))))
print(value().formatted(.number.precision(.significantDigits(upper())).sign(strategy: .always())))
print(Int(value()).formatted(.currency(code: code()).precision(.fractionLength(lower()))))
