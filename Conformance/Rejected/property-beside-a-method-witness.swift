protocol P { func value() -> Int }
struct S: P {
    func value() -> Int { 1 }
    static var value: Int { 2 }
}
let e: any P = S()
print(e.value())
