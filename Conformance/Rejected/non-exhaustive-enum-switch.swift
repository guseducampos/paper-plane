enum Direction {
    case north
    case south
    case east
}
func name(_ direction: Direction) -> String {
    switch direction {
    case .north:
        return "N"
    case .south:
        return "S"
    }
}
print(name(.east))
