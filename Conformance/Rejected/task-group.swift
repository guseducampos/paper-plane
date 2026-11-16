@MainActor
func total() async -> Int {
    await withTaskGroup(of: Int.self) { group in
        for value in 1...3 {
            group.addTask { value }
        }
        var sum = 0
        for await value in group {
            sum += value
        }
        return sum
    }
}

print(await total())
