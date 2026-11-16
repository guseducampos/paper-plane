@Observable
final class Counter {
    var count = 0
}

let counter = Counter()
counter.count += 1
print(counter.count)
