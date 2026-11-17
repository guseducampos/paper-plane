let double: (inout Int) -> Void = { (value: inout Int) in value *= 2 }
var total = 3
double(&total)
print(total)
