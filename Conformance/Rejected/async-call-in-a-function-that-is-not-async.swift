@MainActor
func load() async -> Int {
    1
}

func caller() -> Int {
    await load()
}

print(caller())
