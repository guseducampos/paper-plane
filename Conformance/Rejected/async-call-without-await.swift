@MainActor
func load() async -> Int {
    1
}

@MainActor
func caller() async {
    let value = load()
    print(value)
}

await caller()
