var values = [1, 2, 3]
let change: (inout Int) -> Void = { $0 += values.count }
print("start")
change(&values[0])
print(values)
