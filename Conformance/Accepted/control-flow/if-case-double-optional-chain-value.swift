struct S { var c = 3 }
let x: S?? = S()
let n = 3
if case x??.c ?? 0 = n { print("a") } else { print("b") }
