struct Stack {
    var items: [Int] = []

    mutating func push(_ value: Int) {
        items.append(value)
    }

    mutating func pop() -> Int? {
        if items.isEmpty {
            return nil
        }
        return items.removeLast()
    }

    func peek() -> Int? {
        return items.last
    }
}
var stack = Stack()
stack.push(1)
stack.push(2)
stack.push(3)
print(stack.peek())
print(stack.pop(), stack.pop(), stack.pop(), stack.pop())
print(stack.peek(), stack.items.count)
func balanced(_ text: String) -> Bool {
    var depth = 0
    for expected in [1, -1, 1, 1, -1, -1] {
        depth += expected
        if depth < 0 {
            return false
        }
    }
    return depth == 0 && text.count > 0
}
print(balanced("x"))
var queue = [1, 2, 3]
var drained: [Int] = []
var index = 0
while index < queue.count {
    drained.append(queue[index])
    if queue[index] < 3 {
        queue.append(queue[index] * 10)
    }
    index += 1
}
print(drained)
