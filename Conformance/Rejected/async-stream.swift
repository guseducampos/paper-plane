let numbers = AsyncStream<Int> { continuation in
    continuation.yield(1)
    continuation.finish()
}
print("made")
