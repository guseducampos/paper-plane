@MainActor
func double(_ value: Int) async -> Int {
    value * 2
}

@MainActor
func run() async {
    let values = [1, 2].map { value in
        await double(value)
    }
    print(values)
}

await run()
