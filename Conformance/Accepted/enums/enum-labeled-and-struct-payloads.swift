struct Point {
    var x: Int
    var y: Int
}
enum Command {
    case move(to: Point)
    case resize(width: Int, height: Int)
    case rename(String)
    case batch([Int])
    case nothing
}
func apply(_ command: Command, to point: Point) -> Point {
    switch command {
    case .move(let target):
        return target
    case .resize(let width, let height):
        return Point(x: point.x + width, y: point.y + height)
    case .rename:
        return point
    case .batch(let deltas):
        var result = point
        for delta in deltas {
            result.x += delta
            result.y -= delta
        }
        return result
    case .nothing:
        return point
    }
}
var location = Point(x: 1, y: 1)
let target = Point(x: 10, y: 20)
let commands: [Command] = [.move(to: target), .resize(width: 2, height: 3), .rename("p"), .batch([1, 2, 3]), .nothing]
for command in commands {
    location = apply(command, to: location)
    print(location.x, location.y)
}
location.x = 0
print(target.x)
var stored = Command.move(to: target)
var local = target
local.x = 77
print(local.x, target.x)
func movedX(_ command: Command) -> Int {
    switch command {
    case .move(let moved):
        return moved.x
    default:
        return -1
    }
}
print(movedX(stored))
stored = .move(to: local)
print(movedX(stored))
