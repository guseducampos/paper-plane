protocol P { var name: String { get } }
struct S: P {
    let name: String
    var count: Int { 3 }
}
func g<T: P>(_ t: T) -> Int { t.count }
print(g(S(name: "a")))
