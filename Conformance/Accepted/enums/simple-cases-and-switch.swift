enum Direction {
    case north
    case south
    case east
    case west
}
enum Level {
    case low, medium, high
}
func turnRight(_ direction: Direction) -> Direction {
    switch direction {
    case .north:
        return .east
    case .east:
        return .south
    case .south:
        return .west
    case .west:
        return .north
    }
}
func name(of direction: Direction) -> String {
    switch direction {
    case .north: return "N"
    case .south: return "S"
    case .east: return "E"
    case .west: return "W"
    }
}
func weight(_ level: Level) -> Int {
    switch level {
    case .low:
        return 1
    case .medium:
        return 5
    case .high:
        return 10
    }
}
var heading: Direction = .north
var path = ""
for _ in 0..<5 {
    path += name(of: heading)
    heading = turnRight(heading)
}
print(path)
print(weight(.low) + weight(.medium) + weight(.high))
let levels: [Level] = [.high, .low, .low, .medium]
var total = 0
for level in levels {
    total += weight(level)
}
print(total)
