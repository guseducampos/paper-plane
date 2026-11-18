@MainActor
func load(_ value: inout Int) async {
    value += 1
}

var count = 0
await load(&count)
print(count)
