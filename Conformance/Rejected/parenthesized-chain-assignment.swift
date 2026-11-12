struct S { var b = 0 }
var a: S? = S()
(a?.b) = 1
print(a!.b)
