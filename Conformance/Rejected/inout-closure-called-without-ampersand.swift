let double: (inout Int) -> Void = { $0 *= 2 }
var total = 3
double(total)
print(total)
