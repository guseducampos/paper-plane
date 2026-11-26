protocol P { func f(_ x: Double) -> String }
struct S: P {
    func f(_ x: Double) -> String { "double" }
    func f(_ x: Int) -> String { "int" }
}
func g<T: P>(_ t: T) -> String { t.f(1) }
print(g(S()))
let e: any P = S()
print(e.f(1))
