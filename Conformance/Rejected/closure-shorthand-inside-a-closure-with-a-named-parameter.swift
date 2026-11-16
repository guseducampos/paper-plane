let numbers = [1, 2, 3]
let result = numbers.map {
    numbers.filter { value in value > $0 }.count
}
print(result)
