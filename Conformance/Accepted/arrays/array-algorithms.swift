func bubbleSort(_ input: [Int]) -> [Int] {
    var values = input
    var swapped = true
    while swapped {
        swapped = false
        var i = 0
        while i < values.count - 1 {
            if values[i] > values[i + 1] {
                let held = values[i]
                values[i] = values[i + 1]
                values[i + 1] = held
                swapped = true
            }
            i += 1
        }
    }
    return values
}
func reversed(_ input: [Int]) -> [Int] {
    var result: [Int] = []
    var copy = input
    while !copy.isEmpty {
        result.append(copy.removeLast())
    }
    return result
}
func maximum(_ values: [Int]) -> Int {
    var best = values[0]
    for value in values {
        best = max(best, value)
    }
    return best
}
func binarySearch(_ sorted: [Int], _ target: Int) -> Int {
    var low = 0
    var high = sorted.count - 1
    while low <= high {
        let middle = (low + high) / 2
        if sorted[middle] == target {
            return middle
        }
        if sorted[middle] < target {
            low = middle + 1
        } else {
            high = middle - 1
        }
    }
    return -1
}
func sieve(_ limit: Int) -> [Int] {
    var composite: [Bool] = []
    var fill = 0
    while fill <= limit {
        composite.append(false)
        fill += 1
    }
    var primes: [Int] = []
    var n = 2
    while n <= limit {
        if !composite[n] {
            primes.append(n)
            var multiple = n * n
            while multiple <= limit {
                composite[multiple] = true
                multiple += n
            }
        }
        n += 1
    }
    return primes
}
let data = [5, 2, 9, 1, 5, 6, -3, 0]
let sorted = bubbleSort(data)
print(sorted)
print(data)
print(reversed(data))
print(maximum(data), maximum(sorted))
print(binarySearch(sorted, 6), binarySearch(sorted, 7), binarySearch(sorted, -3))
print(sieve(30))
