let add: (inout Int, Int) -> Void = { $0 += $1 }
var total = 1
add(&total, 2)
print(total)
