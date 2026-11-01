func head(_ values: [Int]) -> Int {
    return values.first!
}
print("heads")
print(head([7, 8]))
let none: [Int] = []
print(head(none))
print("unreachable")
