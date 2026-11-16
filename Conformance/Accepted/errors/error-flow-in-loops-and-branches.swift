enum Problem: Error {
    case odd(Int)
}

func even(_ value: Int) throws -> Int {
    if value % 2 != 0 { throw Problem.odd(value) }
    return value / 2
}

func firstEvenHalf(_ values: [Int]) -> Int {
    for value in values {
        do {
            return try even(value)
        } catch {
            continue
        }
    }
    return -1
}

func classify(_ value: Int) -> String {
    do {
        let half = try even(value)
        if half > 2 {
            return "big"
        }
        return "small"
    } catch {
        return "odd"
    }
}

print(firstEvenHalf([1, 3, 8, 10]))
print(firstEvenHalf([1, 3]))
print([1, 2, 6].map(classify))
var total = 0
outer: for row in 0..<3 {
    for column in 0..<4 {
        do {
            total += try even(row + column)
        } catch Problem.odd(let value) where value > 4 {
            break outer
        } catch {
            continue
        }
    }
}
print(total)
let results = [1, 2, 3, 4].map { try? even($0) }
print(results)
let collected = [4, 5, 6].compactMap { try? even($0) }
print(collected)
do {
    let doubled = try [2, 4].map { value in value * 2 }
    print(doubled)
}
