protocol P { func f(_ x: Int?) -> String }
struct S: P {
    func f(_ x: Int?) -> String { "optional" }
    func f(_ x: Int) -> String { "plain" }
}
func g<T: P>(_ t: T) -> String { t.f(5) }
print(g(S()))
