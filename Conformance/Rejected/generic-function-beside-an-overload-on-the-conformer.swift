protocol P { var name: String { get } }
struct S: P { let name: String }
func describe(_ s: S) -> String { "concrete" }
func describe<T>(_ t: T) -> String { "generic" }
func g<T: P>(_ t: T) -> String { describe(t) }
print(g(S(name: "a")))
