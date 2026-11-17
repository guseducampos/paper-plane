struct Box<T>: Equatable {
    let value: T
}

let a: Box<Int> = Box(value: 1)
let b: Box<Int> = Box(value: 1)
print(a == b)
