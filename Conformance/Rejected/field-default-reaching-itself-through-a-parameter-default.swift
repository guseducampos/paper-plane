func make(_ v: Int = Box().n) -> Int { v }
struct Box { var n: Int = make() }
print(make())
