struct Box<T> {
    var value: T {
        didSet { print("set", oldValue, value) }
    }
}

var numbers = Box<[Int]>(value: [1, 2])
numbers.value.append(3)
numbers.value[0] = 9
var text = Box<String>(value: "a")
text.value += "b"
print(numbers.value, text.value)
