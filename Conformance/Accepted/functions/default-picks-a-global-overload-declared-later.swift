func pick(_ x: Double) -> String { "Double" }
struct Box { static func make(_ v: String = pick(1)) -> String { v } }
func pick(_ x: Int) -> String { "Int" }
print(Box.make())
func describe(_ x: Double) -> String { "Double" }
func show(_ v: String = describe(1)) -> String { v }
func describe(_ x: Int) -> String { "Int" }
print(show())
