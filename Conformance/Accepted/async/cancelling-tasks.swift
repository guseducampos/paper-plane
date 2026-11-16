let sleeper = Task {
    do {
        try await Task.sleep(for: .seconds(30))
        print("woke")
    } catch is CancellationError {
        print("sleep cancelled", Task.isCancelled)
    } catch {
        print("other")
    }
}

let ticker = Task {
    var ticks = 0
    while !Task.isCancelled {
        try? await Task.sleep(for: .milliseconds(25))
        ticks += 1
    }
    print("ticker stopped", ticks > 0)
}

let checker = Task {
    do {
        try Task.checkCancellation()
        print("not cancelled yet")
        try await Task.sleep(for: .seconds(30))
    } catch {
        print("checker", error)
    }
    do {
        try Task.checkCancellation()
    } catch {
        print("still cancelled", error)
    }
}

print("main", Task.isCancelled)
try await Task.sleep(for: .milliseconds(150))
sleeper.cancel()
try await Task.sleep(for: .milliseconds(100))
ticker.cancel()
try await Task.sleep(for: .milliseconds(100))
checker.cancel()
try await Task.sleep(for: .milliseconds(100))
let early = Task {
    print("early runs", Task.isCancelled)
    try? await Task.sleep(nanoseconds: 1_000_000_000)
    print("early done", Task.isCancelled)
}
early.cancel()
try await Task.sleep(for: .milliseconds(100))
print("end")
