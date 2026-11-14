func f(_ g: () -> Int) -> String { "\(g())" }
func f(_ g: () -> String) -> String { g() }

let label = String(1 + 1) + f { let y = 5; return y }
print(label)
