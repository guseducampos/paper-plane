func perIterationConstants() -> [() -> Int] {
    var closures: [() -> Int] = []
    for i in 0..<3 {
        closures.append({ i * 10 })
    }
    return closures
}
func sharedVariable() -> [() -> Int] {
    var closures: [() -> Int] = []
    var shared = 0
    while shared < 3 {
        closures.append({ shared })
        shared += 1
    }
    return closures
}
func snapshotThenShare() -> [() -> Int] {
    var closures: [() -> Int] = []
    var running = 0
    for i in 1...3 {
        running += i
        let snapshot = running
        closures.append({ snapshot })
        closures.append({ running })
    }
    return closures
}
var line = ""
for f in perIterationConstants() {
    line += "\(f()) "
}
print(line)
line = ""
for f in sharedVariable() {
    line += "\(f()) "
}
print(line)
line = ""
for f in snapshotThenShare() {
    line += "\(f()) "
}
print(line)
