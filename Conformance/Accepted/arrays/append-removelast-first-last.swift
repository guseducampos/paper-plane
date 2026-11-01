var stack: [Int] = []
print(stack.first, stack.last)
stack.append(1)
stack.append(2)
stack.append(3)
print(stack, stack.first, stack.last)
let removed = stack.removeLast()
print(removed, stack, stack.count)
print(stack.removeLast(), stack.removeLast(), stack.isEmpty)
print(stack.first, stack.last)
stack.append(9)
print(stack.first, stack.last, stack.first == stack.last)
var names = ["x"]
names.append("y")
names.append("")
print(names.last, names.count)
print(names.removeLast() == "", names.last)
var order = ""
var items = [1, 2, 3, 4, 5]
while !items.isEmpty {
    order += "\(items.removeLast()) "
}
print(order, items.count)
if let first = stack.first {
    print("first is", first + 1)
}
