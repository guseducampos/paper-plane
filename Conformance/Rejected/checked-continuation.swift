@MainActor
func wait() async -> Int {
    await withCheckedContinuation { continuation in
        continuation.resume(returning: 1)
    }
}

print(await wait())
