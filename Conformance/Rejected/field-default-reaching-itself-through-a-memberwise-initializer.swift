print("start")
func g(_ x: Int = Box(a: 0).a) -> Int { x }
struct Box {
    var a: Int
    var n: Int = Box(a: 1).n
}
