struct S { var values: [Int]? = [1, 2]; var n = 5 }
var s = S()
let show = { print(s.n) }
print("before")
s.values?[0] = s.n
show()
