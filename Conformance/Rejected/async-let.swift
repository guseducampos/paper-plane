@MainActor
func load(_ value: Int) async -> Int {
    value
}

async let first = load(1)
print(await first)
