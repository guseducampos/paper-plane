struct S { var values: [Int]? = [1, 2]; var n = 5 }
var s = S()
print("before")
s.values?[0] = s.n
print(s.values ?? [])
