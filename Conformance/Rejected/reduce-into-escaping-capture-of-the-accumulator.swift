var readers: [() -> Int] = []
let total = [1, 2].reduce(into: 0) { acc, x in
    acc += x
    readers.append { acc }
}
print(total, readers.count)
